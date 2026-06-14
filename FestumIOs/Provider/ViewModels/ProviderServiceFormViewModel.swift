import Foundation

@MainActor
final class ProviderServiceFormViewModel: ObservableObject {
    enum Mode: Equatable {
        case create
        case edit(ProviderServiceItem)
    }

    @Published var category: ProviderServiceCategory = .dj
    @Published var name = ""
    @Published var subtitle = ""
    @Published var description = ""
    @Published var unitPriceInput = ""
    @Published var mainImageKey = ""
    @Published var imageKeysInput = ""
    @Published var statusMessage: String?
    @Published var selectedImageData: Data?
    @Published var selectedImageName: String?
    @Published var publishOnSave = true
    @Published var isSaving = false

    let mode: Mode
    private let service: ProviderServicesService

    init(mode: Mode, service: ProviderServicesService = ProviderServicesService()) {
        self.mode = mode
        self.service = service

        if case .edit(let item) = mode {
            category = ProviderServiceCategory.fromAPIValue(item.category)
            name = item.name
            subtitle = item.subtitle
            description = item.description
            unitPriceInput = item.unitPriceCents > 0 ? String(Double(item.unitPriceCents) / 100) : ""
        }
    }

    var title: String {
        switch mode {
        case .create: return "Nuevo servicio"
        case .edit: return "Editar servicio"
        }
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !subtitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        unitPriceCents > 0
    }

    func save() async -> ProviderServiceItem? {
        guard canSave else {
            statusMessage = "Completa nombre, subtitulo y precio."
            return nil
        }

        isSaving = true
        statusMessage = nil
        defer { isSaving = false }

        do {
            let request = ProviderServiceUpsertRequest(
                category: category.apiValue,
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                subtitle: subtitle.trimmingCharacters(in: .whitespacesAndNewlines),
                description: description.trimmingCharacters(in: .whitespacesAndNewlines),
                unitPriceCents: unitPriceCents,
                priceLabel: priceLabel,
                badge: category.defaultBadge,
                mainImageKey: mainImageKey.trimmingCharacters(in: .whitespacesAndNewlines),
                imageKeys: parseList(imageKeysInput)
            )

            let saved: ProviderServiceItem
            switch mode {
            case .create:
                saved = try await service.createService(request)
            case .edit(let item):
                saved = try await service.updateService(serviceId: item.id, request: request)
            }

            guard !saved.id.isEmpty else {
                statusMessage = "El servicio se guardo, pero el servidor no devolvio su identificador."
                return saved
            }
            var finalService = saved
            if case .create = mode, publishOnSave {
                finalService = try await service.updateServiceStatus(serviceId: saved.id, status: "published")
            }
            if let selectedImageData {
                guard !finalService.id.isEmpty else {
                    statusMessage = "No se pudo subir la imagen porque falta el identificador del servicio."
                    return finalService
                }
                return try await service.uploadServiceImage(serviceId: finalService.id, imageData: selectedImageData, isMain: true)
            }
            return finalService
        } catch {
            statusMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo guardar el servicio.")
            return nil
        }
    }

    private var unitPriceCents: Int {
        Int((Self.parseCurrency(unitPriceInput) * 100).rounded())
    }

    private var priceLabel: String {
        unitPriceCents > 0 ? "Desde \(FestumPriceFormatter.currency(cents: unitPriceCents))" : "Cotiza"
    }

    private func parseList(_ raw: String) -> [String] {
        raw.split { char in
            char == "," || char == "\n"
        }
        .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
    }

    static func parseCurrency(_ raw: String) -> Double {
        let allowed = raw.replacingOccurrences(of: "$", with: "")
            .filter { "0123456789.,".contains($0) }
        guard !allowed.isEmpty else { return 0 }
        let lastDot = allowed.lastIndex(of: ".")
        let lastComma = allowed.lastIndex(of: ",")
        let separator = [lastDot, lastComma].compactMap { $0 }.max()
        guard let separator else {
            return Double(allowed.filter { $0.isNumber }) ?? 0
        }
        let tail = allowed[allowed.index(after: separator)...].filter { $0.isNumber }
        let whole = allowed[..<separator].filter { $0.isNumber }
        if tail.count <= 2 {
            return Double("\(whole.isEmpty ? "0" : whole).\(tail)") ?? 0
        }
        return Double(allowed.filter { $0.isNumber }) ?? 0
    }
}

@MainActor
final class ProviderProductFormViewModel: ObservableObject {
    enum Mode: Equatable {
        case create(service: ProviderServiceItem)
        case edit(service: ProviderServiceItem, product: ProviderProductItem)
    }

    @Published var name = ""
    @Published var description = ""
    @Published var priceInput = ""
    @Published var pricingUnit = "Por evento"
    @Published var status: String = "draft"
    @Published var statusMessage: String?
    @Published var selectedImageData: Data?
    @Published var selectedImageName: String?
    @Published var publishOnSave = true
    @Published var isSaving = false

    let mode: Mode
    private let service: ProviderServicesService

    init(mode: Mode, service: ProviderServicesService = ProviderServicesService()) {
        self.mode = mode
        self.service = service

        if case .edit(_, let product) = mode {
            name = product.name
            description = product.description
            priceInput = product.price > 0 ? String(product.price) : ""
            pricingUnit = product.pricingUnit.isEmpty ? "Por evento" : product.pricingUnit
            status = product.normalizedStatus
        }
    }

    var title: String {
        switch mode {
        case .create: return "Nuevo producto"
        case .edit: return "Editar producto"
        }
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Self.parseCurrency(priceInput) > 0 &&
        !pricingUnit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func save() async -> ProviderProductItem? {
        guard canSave else {
            statusMessage = "Completa nombre, precio y unidad."
            return nil
        }

        isSaving = true
        statusMessage = nil
        defer { isSaving = false }

        do {
            let request = ProviderProductUpsertRequest(
                category: category.apiValue,
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                description: description.trimmingCharacters(in: .whitespacesAndNewlines),
                price: Self.parseCurrency(priceInput),
                pricingUnit: pricingUnit.trimmingCharacters(in: .whitespacesAndNewlines),
                details: defaultDetails,
                inclusions: nil,
                policies: nil
            )

            let saved: ProviderProductItem
            switch mode {
            case .create(let serviceItem):
                let created = try await service.createProduct(serviceId: serviceItem.id, request: request)
                saved = created.normalizedStatus == status
                    ? created
                    : try await service.updateProductStatus(productId: created.id, status: status)
            case .edit(_, let product):
                let updated = try await service.updateProduct(productId: product.id, request: request)
                if updated.normalizedStatus != status {
                    saved = try await service.updateProductStatus(productId: product.id, status: status)
                } else {
                    saved = updated
                }
            }

            if let selectedImageData {
                return try await service.uploadProductImage(productId: saved.id, imageData: selectedImageData, isMain: true)
            }
            return saved
        } catch {
            statusMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo guardar el producto.")
            return nil
        }
    }

    private var category: ProviderServiceCategory {
        switch mode {
        case .create(let service), .edit(let service, _):
            return ProviderServiceCategory.fromAPIValue(service.category)
        }
    }

    private var defaultDetails: [String: JSONValue]? {
        switch category {
        case .venue:
            return ["venue_capacity": .int(1)]
        default:
            return nil
        }
    }

    static func parseCurrency(_ raw: String) -> Double {
        ProviderServiceFormViewModel.parseCurrency(raw)
    }
}
