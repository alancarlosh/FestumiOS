import Foundation

struct ProviderHomeResponse: Equatable {
    let providerId: String
    let displayName: String
    let businessName: String
    let avatarURL: String
    let quickStats: ProviderQuickStats
    let featuredServices: [ProviderFeaturedService]

    var headerName: String {
        let business = businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !business.isEmpty {
            return business
        }
        let display = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return display.isEmpty ? "Proveedor" : display
    }

    var subtitle: String {
        businessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Administra tu negocio"
            : displayName
    }
}

struct ProviderQuickStats: Equatable {
    let reservationsThisMonth: Int
    let activeServices: Int
}

struct ProviderFeaturedService: Identifiable, Equatable {
    let id: String
    let title: String
    let category: String
    let status: String
    let priceLabel: String
    let reservations: Int
    let imageURL: String

    var resolvedTitle: String {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Servicio sin titulo" : value
    }

    var resolvedPriceLabel: String {
        let value = priceLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty || value.lowercased() == "cotiza" ? "Precio por definir" : value
    }

    var statusLabel: String {
        switch status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "active", "published", "activo", "publicado":
            return "Activo"
        case "inactive", "draft", "paused", "inactivo", "borrador", "pausado":
            return "Inactivo"
        default:
            return status.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Sin estado" : status
        }
    }
}

struct ProviderNotificationsResponse: Equatable {
    let items: [ProviderNotification]
    let unreadCount: Int
}

struct ProviderNotification: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let createdAt: Date?
    let isUnread: Bool

    var resolvedTitle: String {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Notificacion" : value
    }

    var timeLabel: String {
        guard let createdAt else { return "Fecha por confirmar" }
        let diff = Date().timeIntervalSince(createdAt)
        if diff < 60 { return "Ahora" }
        if diff < 3600 { return "Hace \(Int(diff / 60)) min" }
        if diff < 86400 { return "Hace \(Int(diff / 3600)) h" }
        let days = Int(diff / 86400)
        return days == 1 ? "Ayer" : "Hace \(days) d"
    }
}

enum ProviderHomeMapper {
    static func mapHome(_ payload: Any) throws -> ProviderHomeResponse {
        guard let json = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }

        let stats = json["quick_stats"] as? [String: Any] ?? json["quickStats"] as? [String: Any] ?? [:]
        let featuredRaw = json["featured_services"] as? [[String: Any]]
            ?? json["featuredServices"] as? [[String: Any]]
            ?? []

        return ProviderHomeResponse(
            providerId: readString(json, keys: ["provider_id", "providerId", "id"]),
            displayName: readString(json, keys: ["display_name", "displayName", "name"]),
            businessName: readString(json, keys: ["business_name", "businessName"]),
            avatarURL: ImageURLResolver.resolve(
                from: json,
                useCase: .list,
                directKeys: ["avatar_url", "avatarUrl", "image_url", "url"],
                objectKeys: ["avatar", "image"],
                listKeys: ["images"]
            ),
            quickStats: ProviderQuickStats(
                reservationsThisMonth: readInt(stats, keys: ["reservations_this_month", "reservationsThisMonth"]),
                activeServices: readInt(stats, keys: ["active_services", "activeServices"])
            ),
            featuredServices: featuredRaw.map(mapFeaturedService)
        )
    }

    static func mapNotifications(_ payload: Any) throws -> ProviderNotificationsResponse {
        guard let json = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }

        let itemsRaw = json["items"] as? [[String: Any]]
            ?? json["notifications"] as? [[String: Any]]
            ?? json["results"] as? [[String: Any]]
            ?? []

        return ProviderNotificationsResponse(
            items: itemsRaw.map(mapNotification),
            unreadCount: readInt(json, keys: ["unread_count", "unreadCount"])
        )
    }

    private static func mapFeaturedService(_ json: [String: Any]) -> ProviderFeaturedService {
        ProviderFeaturedService(
            id: readString(json, keys: ["id"]),
            title: readString(json, keys: ["title", "name"]),
            category: readString(json, keys: ["category"]),
            status: readString(json, keys: ["status"]),
            priceLabel: readString(json, keys: ["price_label", "priceLabel"]),
            reservations: readInt(json, keys: ["reservations", "reservations_count", "reservationsCount"]),
            imageURL: ImageURLResolver.resolve(
                from: json,
                useCase: .list,
                directKeys: ["main_image_url", "image_url", "asset_url", "url"],
                objectKeys: ["main_image", "image", "asset"],
                listKeys: ["images", "image_urls"]
            )
        )
    }

    private static func mapNotification(_ json: [String: Any]) -> ProviderNotification {
        ProviderNotification(
            id: readString(json, keys: ["id"]),
            title: readString(json, keys: ["title"]),
            subtitle: readString(json, keys: ["subtitle", "body", "message"]),
            createdAt: readDate(json, keys: ["created_at", "createdAt"]),
            isUnread: readBool(json, keys: ["is_unread", "isUnread", "unread"])
        )
    }

    private static func readString(_ json: [String: Any], keys: [String]) -> String {
        for key in keys {
            guard let value = json[key] else { continue }
            let text = String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty, text.lowercased() != "null" {
                return text
            }
        }
        return ""
    }

    private static func readInt(_ json: [String: Any], keys: [String]) -> Int {
        for key in keys {
            guard let value = json[key] else { continue }
            if let intValue = value as? Int { return intValue }
            if let number = value as? NSNumber { return number.intValue }
            if let parsed = Int(String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)) {
                return parsed
            }
        }
        return 0
    }

    private static func readBool(_ json: [String: Any], keys: [String]) -> Bool {
        for key in keys {
            guard let value = json[key] else { continue }
            if let boolValue = value as? Bool { return boolValue }
            let text = String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if ["true", "1", "yes", "si"].contains(text) { return true }
        }
        return false
    }

    private static func readDate(_ json: [String: Any], keys: [String]) -> Date? {
        let value = readString(json, keys: keys)
        guard !value.isEmpty else { return nil }
        return ISO8601DateFormatter().date(from: value)
    }
}
