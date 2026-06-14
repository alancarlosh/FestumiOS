import Foundation

@MainActor
final class ProviderHomeViewModel: ObservableObject {
    @Published private(set) var home: ProviderHomeResponse?
    @Published private(set) var notifications: [ProviderNotification] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isMutatingNotifications = false
    @Published var errorMessage: String?

    private let service: ProviderHomeService

    init(service: ProviderHomeService = ProviderHomeService()) {
        self.service = service
    }

    var unreadCount: Int {
        notifications.filter(\.isUnread).count
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let homeResponse = service.getHome()
            async let notificationsResponse = service.getNotifications()

            home = try await homeResponse
            let response = try await notificationsResponse
            notifications = response.items
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "No pudimos cargar el inicio del proveedor."
        }
    }

    func markAsRead(_ notification: ProviderNotification) async {
        guard !isMutatingNotifications else { return }
        isMutatingNotifications = true
        defer { isMutatingNotifications = false }

        do {
            try await service.markNotificationAsRead(notification.id)
            await reloadNotifications()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "No pudimos actualizar la notificacion."
        }
    }

    func markAllAsRead() async {
        guard !isMutatingNotifications else { return }
        isMutatingNotifications = true
        defer { isMutatingNotifications = false }

        do {
            try await service.markAllNotificationsAsRead()
            await reloadNotifications()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "No pudimos actualizar las notificaciones."
        }
    }

    func clearNotifications() async {
        guard !isMutatingNotifications else { return }
        let previous = notifications
        notifications = []
        isMutatingNotifications = true
        defer { isMutatingNotifications = false }

        do {
            try await service.clearNotifications()
        } catch {
            notifications = previous
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "No pudimos borrar las notificaciones."
        }
    }

    private func reloadNotifications() async {
        do {
            notifications = try await service.getNotifications().items
        } catch {
            // Keep visible notifications if only the background refresh fails.
        }
    }
}
