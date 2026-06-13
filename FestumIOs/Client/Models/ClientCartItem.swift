import Foundation

struct ClientCartItem: Identifiable, Equatable, Decodable, Encodable {
    let id: String
    let serviceId: String
    let name: String
    let quantity: Int
    let unitPriceCents: Int
    let serviceName: String?
    let productId: String?
    let productName: String?
    let selectedProductIds: [String]

    init(
        id: String,
        serviceId: String? = nil,
        name: String,
        quantity: Int,
        unitPriceCents: Int,
        serviceName: String? = nil,
        productId: String? = nil,
        productName: String? = nil,
        selectedProductIds: [String] = []
    ) {
        self.id = id
        self.serviceId = serviceId ?? id
        self.name = name
        self.quantity = quantity
        self.unitPriceCents = unitPriceCents
        self.serviceName = serviceName
        self.productId = productId
        self.productName = productName
        self.selectedProductIds = selectedProductIds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? ""
        serviceId = try container.decodeIfPresent(String.self, forKey: .serviceId) ?? id
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        quantity = try container.decodeIfPresent(Int.self, forKey: .quantity) ?? 1
        unitPriceCents = try container.decodeIfPresent(Int.self, forKey: .unitPriceCents) ?? 0
        serviceName = try container.decodeIfPresent(String.self, forKey: .serviceName)
        productId = try container.decodeIfPresent(String.self, forKey: .productId)
        productName = try container.decodeIfPresent(String.self, forKey: .productName)
        selectedProductIds = try container.decodeIfPresent([String].self, forKey: .selectedProductIds) ?? []
    }

    var resolvedServiceName: String {
        let explicit = (serviceName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !explicit.isEmpty {
            return explicit
        }

        let fallback = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if fallback.contains(" · ") {
            return fallback.components(separatedBy: " · ").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Servicio"
        }
        return fallback.isEmpty ? "Servicio" : fallback
    }

    var resolvedProductName: String? {
        let explicit = (productName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !explicit.isEmpty {
            return explicit
        }

        let parts = name.components(separatedBy: " · ")
        guard parts.count > 1 else { return nil }
        let joined = parts.dropFirst().joined(separator: " · ").trimmingCharacters(in: .whitespacesAndNewlines)
        return joined.isEmpty ? nil : joined
    }

    var lineTotalCents: Int {
        max(quantity, 1) * max(unitPriceCents, 0)
    }

    var priceLabel: String {
        FestumPriceFormatter.currency(cents: lineTotalCents)
    }
}
