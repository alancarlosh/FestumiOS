import Foundation

struct ProviderOrderRequestItem: Identifiable, Equatable {
    let id: String
    let serviceId: String
    let serviceName: String
    let productId: String
    let productName: String
    let clientName: String
    let eventDate: Date?
    let totalLabel: String
    let status: String
    let notes: String

    var resolvedServiceName: String {
        let value = serviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Servicio" : value
    }

    var resolvedProductName: String {
        let value = productName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? resolvedServiceName : value
    }

    var resolvedClientName: String {
        let value = clientName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Cliente" : value
    }

    var resolvedTotalLabel: String {
        let value = totalLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "-" : value
    }

    var eventDateLabel: String {
        guard let eventDate else { return "Fecha por confirmar" }
        return ProviderReservationDateFormatter.medium.string(from: eventDate)
    }
}

struct ProviderBookingSummary: Identifiable, Equatable {
    let id: String
    let bookingId: String
    let providerId: String
    let serviceId: String
    let serviceName: String
    let productId: String
    let productName: String
    let customerName: String
    let customerImageURL: String
    let customerPhone: String
    let contactEmail: String
    let date: Date?
    let hasExplicitEventDate: Bool
    let time: String
    let eventType: String
    let guests: Int
    let eventLocation: String
    let totalAmount: Double
    let paidAmount: Double
    let pendingAmount: Double
    let status: String
    let rawStatus: String
    let notes: String

    var resolvedCustomerName: String {
        let value = customerName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Cliente" : value
    }

    var dateLabel: String {
        guard let date, hasExplicitEventDate else { return "Fecha por confirmar" }
        return ProviderReservationDateFormatter.medium.string(from: date)
    }

    var statusLabel: String {
        let value = status.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? rawStatus : value
    }
}

struct ProviderProductReservationSummary: Identifiable, Equatable {
    let id: String
    let serviceId: String
    let serviceName: String
    let productName: String
    let category: String
    let imageURL: String
    let nextBooking: ProviderBookingSummary?
    let reservationsCount: Int

    var resolvedServiceName: String {
        let service = serviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !service.isEmpty { return service }
        let product = productName.trimmingCharacters(in: .whitespacesAndNewlines)
        return product.isEmpty ? "Servicio" : product
    }

    var resolvedProductName: String {
        let product = productName.trimmingCharacters(in: .whitespacesAndNewlines)
        return product.isEmpty ? resolvedServiceName : product
    }
}

struct ProviderReservationsPayload: Equatable {
    let requests: [ProviderOrderRequestItem]
    let products: [ProviderProductReservationSummary]
}

enum ProviderReservationDateFormatter {
    static let medium: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()
}

enum ProviderReservationMapper {
    static func mapOrderRequests(_ payload: Any) throws -> [ProviderOrderRequestItem] {
        if let list = payload as? [[String: Any]] {
            return list.map(mapOrderRequest)
        }
        guard let json = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }
        return readList(json, keys: ["items", "requests", "results"]).map(mapOrderRequest)
    }

    static func mapProductReservations(_ payload: Any) throws -> [ProviderProductReservationSummary] {
        guard let json = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }
        return readList(json, keys: ["items", "products", "results"]).map(mapProductReservation)
    }

    static func mapBooking(_ json: [String: Any]) -> ProviderBookingSummary {
        let explicitDate = readDate(json, keys: ["event_date", "booking_date", "reservation_date"])
        let fallbackDate = readDate(json, keys: ["date"])
        let startTime = readString(json, keys: ["start_time"])
        let endTime = readString(json, keys: ["end_time"])
        let timeLabel = readString(json, keys: ["time_label"])
        let total = readDouble(json, keys: ["total_amount"])
        let paid = readDouble(json, keys: ["paid_amount"])
        let pending = readDouble(json, keys: ["pending_amount"])

        return ProviderBookingSummary(
            id: readString(json, keys: ["id", "booking_id"]),
            bookingId: readString(json, keys: ["booking_id", "id"]),
            providerId: readString(json, keys: ["provider_id"]),
            serviceId: readString(json, keys: ["service_id"]),
            serviceName: readString(json, keys: ["service_name"]),
            productId: readString(json, keys: ["product_id"]),
            productName: readString(json, keys: ["product_name"]),
            customerName: readString(json, keys: ["customer_name", "client_name"]),
            customerImageURL: ImageURLResolver.resolve(
                from: json,
                useCase: .list,
                directKeys: ["customer_image_url", "avatar_url", "image_url"],
                objectKeys: ["customer_image", "avatar", "image"],
                listKeys: ["images"]
            ),
            customerPhone: readString(json, keys: ["contact_phone", "customer_phone", "phone"]),
            contactEmail: readString(json, keys: ["contact_email"]),
            date: explicitDate ?? fallbackDate,
            hasExplicitEventDate: explicitDate != nil,
            time: timeLabel.isEmpty ? mergeTimeRange(startTime, endTime) : timeLabel,
            eventType: readString(json, keys: ["event_type"]),
            guests: readInt(json, keys: ["guests"]),
            eventLocation: readString(json, keys: ["event_location"]),
            totalAmount: total,
            paidAmount: paid,
            pendingAmount: pending > 0 ? pending : total - paid,
            status: readString(json, keys: ["status_label", "status"]),
            rawStatus: readString(json, keys: ["status", "status_label"]),
            notes: readString(json, keys: ["notes"])
        )
    }

    private static func mapOrderRequest(_ json: [String: Any]) -> ProviderOrderRequestItem {
        ProviderOrderRequestItem(
            id: readString(json, keys: ["id"]),
            serviceId: readString(json, keys: ["service_id"]),
            serviceName: readString(json, keys: ["service_name", "title"]),
            productId: readString(json, keys: ["product_id"]),
            productName: readString(json, keys: ["product_name"]),
            clientName: readString(json, keys: ["client_name", "customer_name"]),
            eventDate: readDate(json, keys: ["event_date", "requested_date", "date", "created_at"]),
            totalLabel: readString(json, keys: ["total_label"]),
            status: readString(json, keys: ["status", "request_status"]),
            notes: readString(json, keys: ["notes"])
        )
    }

    private static func mapProductReservation(_ json: [String: Any]) -> ProviderProductReservationSummary {
        let nextBookingRaw = (json["next_booking"] as? [String: Any])
        return ProviderProductReservationSummary(
            id: readString(json, keys: ["id"]),
            serviceId: readString(json, keys: ["service_id"]),
            serviceName: readString(json, keys: ["service_name", "service_title"]),
            productName: readString(json, keys: ["product_name", "name"]),
            category: readString(json, keys: ["category"]),
            imageURL: ImageURLResolver.resolve(
                from: json,
                useCase: .list,
                directKeys: ["image_url", "main_image_url", "url"],
                objectKeys: ["image", "main_image", "asset"],
                listKeys: ["images", "image_urls"]
            ),
            nextBooking: nextBookingRaw.map(mapBooking),
            reservationsCount: readInt(json, keys: ["reservations_count", "bookings_count", "reservations"])
        )
    }

    private static func readList(_ json: [String: Any], keys: [String]) -> [[String: Any]] {
        for key in keys {
            if let list = json[key] as? [[String: Any]] { return list }
            if let list = json[key] as? [Any] {
                return list.compactMap { $0 as? [String: Any] }
            }
        }
        return []
    }

    private static func readString(_ json: [String: Any], keys: [String]) -> String {
        for key in keys {
            guard let value = json[key] else { continue }
            let text = String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty, text.lowercased() != "null" { return text }
        }
        return ""
    }

    private static func readInt(_ json: [String: Any], keys: [String]) -> Int {
        for key in keys {
            guard let value = json[key] else { continue }
            if let intValue = value as? Int { return intValue }
            if let number = value as? NSNumber { return number.intValue }
            if let parsed = Int(String(describing: value)) { return parsed }
        }
        return 0
    }

    private static func readDouble(_ json: [String: Any], keys: [String]) -> Double {
        for key in keys {
            guard let value = json[key] else { continue }
            if let doubleValue = value as? Double { return doubleValue }
            if let number = value as? NSNumber { return number.doubleValue }
            if let parsed = Double(String(describing: value)) { return parsed }
        }
        return 0
    }

    private static func readDate(_ json: [String: Any], keys: [String]) -> Date? {
        let raw = readString(json, keys: keys)
        guard !raw.isEmpty else { return nil }
        if let iso = ISO8601DateFormatter().date(from: raw) { return iso }
        return nil
    }

    private static func mergeTimeRange(_ start: String, _ end: String) -> String {
        if start.isEmpty && end.isEmpty { return "" }
        if !start.isEmpty && !end.isEmpty { return "\(hhmm(start)) - \(hhmm(end))" }
        return hhmm(start.isEmpty ? end : start)
    }

    private static func hhmm(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.count >= 5 ? String(trimmed.prefix(5)) : trimmed
    }
}
