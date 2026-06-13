import Foundation

protocol ClientOrdersServicing {
    func getOrders(includeItems: Bool) async throws -> [ClientOrderItem]
    func getOrder(id: String) async throws -> ClientOrderItem?
    func updateStatus(orderId: String, status: ClientOrderStatus) async throws
    func submitOrderRequest(items: [ClientCartItem], eventDate: Date, notes: String?) async throws -> ClientOrderItem
    func checkoutCart() async throws -> ClientOrderItem
}

private struct UpdateOrderStatusRequest: Encodable {
    let status: String
}

private struct SubmitClientOrderRequest: Encodable {
    let eventDate: String
    let notes: String?
    let items: [SubmitClientOrderItem]
}

private struct SubmitClientOrderItem: Encodable {
    let serviceId: String
    let selectedProductIds: [String]?
    let productId: String?
    let productName: String?
    let serviceName: String?
}

final class ClientOrdersService: ClientOrdersServicing {
    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func getOrders(includeItems: Bool = false) async throws -> [ClientOrderItem] {
        let payload = try await apiClient.getJSON(
            "/api/v1/client/orders",
            query: includeItems ? [URLQueryItem(name: "include_items", value: "true")] : []
        )
        return try ClientOrderMapper.mapOrders(from: payload)
    }

    func getOrder(id: String) async throws -> ClientOrderItem? {
        let normalized = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return nil }
        do {
            let payload = try await apiClient.getJSON("/api/v1/client/orders/\(normalized)")
            return try ClientOrderMapper.mapCheckoutResponse(payload)
        } catch APIError.server(let statusCode, _) where statusCode == 404 {
            return nil
        }
    }

    func updateStatus(orderId: String, status: ClientOrderStatus) async throws {
        let normalized = orderId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { throw APIError.invalidURL }
        let _: EmptyResponse = try await apiClient.patch(
            "/api/v1/client/orders/\(normalized)/status",
            body: UpdateOrderStatusRequest(status: status.rawValue)
        )
    }

    func submitOrderRequest(items: [ClientCartItem], eventDate: Date, notes: String?) async throws -> ClientOrderItem {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        let request = SubmitClientOrderRequest(
            eventDate: formatter.string(from: eventDate),
            notes: notes?.nilIfBlank,
            items: items.map {
                SubmitClientOrderItem(
                    serviceId: $0.serviceId,
                    selectedProductIds: $0.selectedProductIds.isEmpty ? nil : $0.selectedProductIds,
                    productId: $0.productId?.nilIfBlank,
                    productName: $0.productName?.nilIfBlank,
                    serviceName: $0.serviceName?.nilIfBlank
                )
            }
        )

        do {
            let payload = try await apiClient.postJSON("/api/v1/client/orders/requests", body: request)
            return try ClientOrderMapper.mapCheckoutResponse(payload)
        } catch APIError.server(let statusCode, _) where [404, 405, 501].contains(statusCode) {
            return try await checkoutCart()
        }
    }

    func checkoutCart() async throws -> ClientOrderItem {
        let payload = try await apiClient.postJSON("/api/v1/client/orders/checkout", body: EmptyBody())
        return try ClientOrderMapper.mapCheckoutResponse(payload)
    }
}

private struct EmptyBody: Encodable {}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
