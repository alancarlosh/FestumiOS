import Foundation

final class ProviderReservationsService {
    private let apiClient: APIClient
    private let servicesService: ProviderServicesService

    init(
        apiClient: APIClient = .shared,
        servicesService: ProviderServicesService = ProviderServicesService()
    ) {
        self.apiClient = apiClient
        self.servicesService = servicesService
    }

    func load() async throws -> ProviderReservationsPayload {
        async let requests = getOrderRequests()
        async let products = getProductReservations()
        return try await ProviderReservationsPayload(requests: requests, products: products)
    }

    func getOrderRequests() async throws -> [ProviderOrderRequestItem] {
        let payload = try await apiClient.getJSON("/api/v1/providers/me/order-requests")
        return try ProviderReservationMapper.mapOrderRequests(payload)
    }

    func getProductReservations() async throws -> [ProviderProductReservationSummary] {
        let payload = try await apiClient.getJSON("/api/v1/providers/me/products/reservations")
        return try ProviderReservationMapper.mapProductReservations(payload)
    }

    func decideRequest(requestId: String, accept: Bool) async throws {
        _ = try await apiClient.patchJSON(
            "/api/v1/providers/me/order-requests/\(requestId)/decision",
            body: DecisionRequest(decision: accept ? "accepted" : "rejected")
        )
    }

    func deleteProduct(productId: String) async throws {
        try await servicesService.deleteProduct(productId: productId)
    }
}

private struct DecisionRequest: Encodable {
    let decision: String
}
