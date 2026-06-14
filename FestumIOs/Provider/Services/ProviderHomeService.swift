import Foundation

final class ProviderHomeService {
    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func getHome() async throws -> ProviderHomeResponse {
        let payload = try await apiClient.getJSON("/api/v1/providers/me/home")
        return try ProviderHomeMapper.mapHome(payload)
    }

    func getNotifications() async throws -> ProviderNotificationsResponse {
        let payload = try await apiClient.getJSON("/api/v1/providers/me/notifications")
        return try ProviderHomeMapper.mapNotifications(payload)
    }

    func markNotificationAsRead(_ id: String) async throws {
        let normalized = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return }
        let _: EmptyResponse = try await apiClient.patch(
            "/api/v1/providers/me/notifications/\(normalized)/read",
            body: Optional<String>.none
        )
    }

    func markAllNotificationsAsRead() async throws {
        let _: EmptyResponse = try await apiClient.patch(
            "/api/v1/providers/me/notifications/read-all",
            body: Optional<String>.none
        )
    }

    func clearNotifications() async throws {
        let _: EmptyResponse = try await apiClient.delete(
            "/api/v1/providers/me/notifications",
            body: Optional<String>.none
        )
    }
}
