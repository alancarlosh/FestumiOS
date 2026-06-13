import Foundation

protocol ClientCartServicing {
    func getItems() async throws -> [ClientCartItem]
    func containsService(_ serviceId: String) async throws -> Bool
    func addService(
        serviceId: String,
        name: String,
        unitPriceCents: Int,
        productId: String?,
        productName: String?,
        selectedProductIds: [String]
    ) async throws -> Bool
    func removeItem(id: String) async throws -> ClientCartItem?
    func restore(item: ClientCartItem, index: Int) async throws
    func clear() async throws
}

struct AddClientCartItemRequest: Encodable {
    let serviceId: String
    let name: String
    let unitPriceCents: Int
    let productId: String?
    let productName: String?
    let selectedProductIds: [String]?
}

private struct AddClientCartItemResponse: Decodable {
    let added: Bool?
}

private struct ContainsCartItemResponse: Decodable {
    let contains: Bool
}

private struct RestoreClientCartItemRequest: Encodable {
    let item: ClientCartItem
    let index: Int
}

final class ClientCartService: ClientCartServicing {
    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func getItems() async throws -> [ClientCartItem] {
        let payload = try await apiClient.getJSON("/api/v1/client/cart")
        return try Self.mapItems(from: payload)
    }

    func containsService(_ serviceId: String) async throws -> Bool {
        let response: ContainsCartItemResponse = try await apiClient.get("/api/v1/client/cart/contains/\(serviceId)")
        return response.contains
    }

    func addService(
        serviceId: String,
        name: String,
        unitPriceCents: Int,
        productId: String? = nil,
        productName: String? = nil,
        selectedProductIds: [String] = []
    ) async throws -> Bool {
        let cleanSelection = selectedProductIds
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let request = AddClientCartItemRequest(
            serviceId: serviceId,
            name: name,
            unitPriceCents: unitPriceCents,
            productId: productId?.nilIfBlank,
            productName: productName?.nilIfBlank,
            selectedProductIds: cleanSelection.isEmpty ? nil : cleanSelection
        )

        do {
            let response: AddClientCartItemResponse = try await apiClient.post("/api/v1/client/cart/items", body: request)
            return response.added != false
        } catch APIError.server(let statusCode, _) where statusCode == 422 && !cleanSelection.isEmpty {
            let fallback = AddClientCartItemRequest(
                serviceId: serviceId,
                name: name,
                unitPriceCents: unitPriceCents,
                productId: productId?.nilIfBlank,
                productName: productName?.nilIfBlank,
                selectedProductIds: nil
            )
            let response: AddClientCartItemResponse = try await apiClient.post("/api/v1/client/cart/items", body: fallback)
            return response.added != false
        } catch APIError.server(let statusCode, _) where statusCode == 409 {
            return false
        }
    }

    func removeItem(id: String) async throws -> ClientCartItem? {
        do {
            guard let payload = try await apiClient.deleteJSON("/api/v1/client/cart/items/\(id)") else {
                return nil
            }
            return try Self.mapItem(from: payload)
        } catch APIError.server(let statusCode, _) where statusCode == 404 {
            return nil
        }
    }

    func restore(item: ClientCartItem, index: Int) async throws {
        let request = RestoreClientCartItemRequest(item: item, index: index)
        let _: EmptyResponse = try await apiClient.post("/api/v1/client/cart/restore", body: request)
    }

    func clear() async throws {
        let _: EmptyResponse = try await apiClient.delete("/api/v1/client/cart", body: Optional<String>.none)
    }

    private static func mapItems(from payload: Any?) throws -> [ClientCartItem] {
        if let list = payload as? [[String: Any]] {
            return try list.map(mapItem)
        }

        if let map = payload as? [String: Any] {
            for key in ["items", "cart_items", "cart", "results"] {
                if let list = map[key] as? [[String: Any]] {
                    return try list.map(mapItem)
                }
            }
        }

        return []
    }

    private static func mapItem(from payload: Any) throws -> ClientCartItem? {
        guard let map = payload as? [String: Any], !map.isEmpty else {
            return nil
        }
        return try mapItem(map)
    }

    private static func mapItem(_ map: [String: Any]) throws -> ClientCartItem {
        let data = try JSONSerialization.data(withJSONObject: map)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(ClientCartItem.self, from: data)
    }
}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
