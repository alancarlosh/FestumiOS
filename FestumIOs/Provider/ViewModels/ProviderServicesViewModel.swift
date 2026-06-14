import Foundation

@MainActor
final class ProviderServicesViewModel: ObservableObject {
    @Published var services: [ProviderServiceItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var mutatingServiceIds: Set<String> = []

    private let service: ProviderServicesService

    init(service: ProviderServicesService = ProviderServicesService()) {
        self.service = service
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            services = try await service.getServices().items
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudieron cargar los servicios.")
        }
    }

    func toggleStatus(_ item: ProviderServiceItem) async {
        guard let index = services.firstIndex(where: { $0.id == item.id }) else { return }
        let nextStatus = item.isPublished ? "inactive" : "published"
        mutatingServiceIds.insert(item.id)
        defer { mutatingServiceIds.remove(item.id) }

        do {
            services[index] = try await service.updateServiceStatus(serviceId: item.id, status: nextStatus)
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo actualizar el estado.")
        }
    }

    func delete(_ item: ProviderServiceItem) async {
        mutatingServiceIds.insert(item.id)
        defer { mutatingServiceIds.remove(item.id) }

        do {
            try await service.deleteService(serviceId: item.id)
            services.removeAll { $0.id == item.id }
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo eliminar el servicio.")
        }
    }

    func upsert(_ item: ProviderServiceItem) {
        if let index = services.firstIndex(where: { $0.id == item.id }) {
            services[index] = item
        } else {
            services.insert(item, at: 0)
        }
    }

    func isMutating(_ item: ProviderServiceItem) -> Bool {
        mutatingServiceIds.contains(item.id)
    }
}

@MainActor
final class ProviderServiceProductsViewModel: ObservableObject {
    @Published var products: [ProviderProductItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var deletingProductIds: Set<String> = []

    let service: ProviderServiceItem
    private let providerService: ProviderServicesService

    init(service: ProviderServiceItem, providerService: ProviderServicesService = ProviderServicesService()) {
        self.service = service
        self.providerService = providerService
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            products = try await providerService.getProducts(serviceId: service.id).items
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudieron cargar los productos.")
        }
    }

    func delete(_ product: ProviderProductItem) async {
        deletingProductIds.insert(product.id)
        defer { deletingProductIds.remove(product.id) }

        do {
            try await providerService.deleteProduct(productId: product.id)
            products.removeAll { $0.id == product.id }
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo eliminar el producto.")
        }
    }

    func upsert(_ product: ProviderProductItem) {
        if let index = products.firstIndex(where: { $0.id == product.id }) {
            products[index] = product
        } else {
            products.insert(product, at: 0)
        }
    }

    func isDeleting(_ product: ProviderProductItem) -> Bool {
        deletingProductIds.contains(product.id)
    }
}

enum APIErrorMessageMapper {
    static func message(from error: Error, fallback: String) -> String {
        if let apiError = error as? APIError {
            switch apiError {
            case .server(_, let message):
                return message?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? message! : fallback
            case .unauthorized:
                return "Tu sesion expiro. Inicia sesion nuevamente."
            case .invalidURL:
                return "La URL del servicio no es valida."
            case .invalidResponse:
                return "La respuesta del servidor no fue valida."
            case .decoding:
                return "No se pudo leer la respuesta del servidor."
            case .transport(let underlying):
                return underlying.localizedDescription
            }
        }
        return error.localizedDescription.isEmpty ? fallback : error.localizedDescription
    }
}
