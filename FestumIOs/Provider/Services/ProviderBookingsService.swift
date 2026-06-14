import Foundation

final class ProviderBookingsService {
    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func availability(productId: String, year: Int, month: Int) async throws -> ProviderAvailabilityMonth {
        let payload = try await apiClient.getJSON(
            "/api/v1/providers/me/products/\(productId)/availability",
            query: [
                URLQueryItem(name: "year", value: "\(year)"),
                URLQueryItem(name: "month", value: "\(month)")
            ]
        )
        return try ProviderBookingMapper.mapAvailability(payload)
    }

    func createManualBooking(productId: String, payload: ProviderManualBookingPayload) async throws -> ProviderBookingSummary {
        guard let response = try await apiClient.postJSON(
            "/api/v1/providers/me/products/\(productId)/bookings/manual",
            body: payload
        ) else {
            throw APIError.invalidResponse
        }
        return try ProviderBookingMapper.mapBookingPayload(response)
    }

    func bookingDetail(bookingId: String) async throws -> ProviderBookingSummary {
        let response = try await apiClient.getJSON("/api/v1/providers/me/bookings/\(bookingId)")
        return try ProviderBookingMapper.mapBookingPayload(response)
    }

    func updateBooking(bookingId: String, payload: ProviderUpdateBookingPayload) async throws -> ProviderBookingSummary {
        guard let response = try await apiClient.patchJSON(
            "/api/v1/providers/me/bookings/\(bookingId)",
            body: payload
        ) else {
            throw APIError.invalidResponse
        }
        return try ProviderBookingMapper.mapBookingPayload(response)
    }

    func updateBookingStatus(bookingId: String, status: String) async throws -> ProviderBookingSummary {
        guard let response = try await apiClient.patchJSON(
            "/api/v1/providers/me/bookings/\(bookingId)/status",
            body: ProviderBookingStatusPayload(status: status)
        ) else {
            throw APIError.invalidResponse
        }
        return try ProviderBookingMapper.mapBookingPayload(response)
    }

    func block(productId: String, date: Date) async throws {
        _ = try await apiClient.postJSON(
            "/api/v1/providers/me/products/\(productId)/availability/blocks",
            body: ProviderDateBlockPayload(date: ProviderBookingMapper.apiDate(date))
        )
    }

    func unblock(productId: String, date: Date) async throws {
        _ = try await apiClient.deleteJSON(
            "/api/v1/providers/me/products/\(productId)/availability/blocks",
            body: ProviderDateBlockPayload(date: ProviderBookingMapper.apiDate(date))
        )
    }
}
