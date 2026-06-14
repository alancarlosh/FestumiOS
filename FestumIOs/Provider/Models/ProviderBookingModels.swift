import Foundation

enum ProviderAvailabilityStatus: String, Equatable {
    case available
    case reserved
    case blocked
}

struct ProviderAvailabilityDay: Identifiable, Equatable {
    let date: Date
    let status: ProviderAvailabilityStatus
    let booking: ProviderBookingSummary?

    var id: Date { date }
}

struct ProviderAvailabilityMonth: Equatable {
    let productId: String
    let productName: String
    let year: Int
    let month: Int
    let days: [ProviderAvailabilityDay]
}

struct ProviderManualBookingPayload: Encodable {
    let customerName: String
    let customerImageUrl: String
    let eventDate: String
    let hasSpecificSchedule: Bool
    let startTime: String?
    let endTime: String?
    let eventType: String
    let guests: Int
    let contactPhone: String
    let contactEmail: String
    let eventLocation: String
    let paymentDetails: String
    let totalAmount: Double
    let paidAmount: Double
    let notes: String
}

struct ProviderUpdateBookingPayload: Encodable {
    let customerName: String
    let eventDate: String
    let hasSpecificSchedule: Bool
    let startTime: String?
    let endTime: String?
    let eventType: String
    let guests: Int
    let contactPhone: String
    let contactEmail: String
    let eventLocation: String
    let paymentDetails: String
    let totalAmount: Double
    let paidAmount: Double
    let notes: String
}

struct ProviderBookingStatusPayload: Encodable {
    let status: String
}

struct ProviderDateBlockPayload: Encodable {
    let date: String
}

enum ProviderBookingMapper {
    static func mapBookingPayload(_ payload: Any) throws -> ProviderBookingSummary {
        if let json = payload as? [String: Any] {
            if let booking = nestedObject(json, keys: ["booking", "item", "data"]) {
                return ProviderReservationMapper.mapBooking(booking)
            }
            return ProviderReservationMapper.mapBooking(json)
        }
        throw APIError.invalidResponse
    }

    static func mapAvailability(_ payload: Any) throws -> ProviderAvailabilityMonth {
        guard let json = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }

        let days = readList(json, keys: ["days", "items", "results"]).map { day in
            ProviderAvailabilityDay(
                date: readDate(day, keys: ["date"]) ?? Date(),
                status: availabilityStatus(from: readString(day, keys: ["status"])),
                booking: nestedObject(day, keys: ["booking"]).map(ProviderReservationMapper.mapBooking)
            )
        }

        return ProviderAvailabilityMonth(
            productId: readString(json, keys: ["product_id", "id"]),
            productName: readString(json, keys: ["product_name", "name"]),
            year: readInt(json, keys: ["year"]),
            month: readInt(json, keys: ["month"]),
            days: days
        )
    }

    static func dateOnly(_ date: Date) -> Date {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return Calendar.current.date(from: components) ?? date
    }

    static func apiDate(_ date: Date) -> String {
        apiDateFormatter.string(from: dateOnly(date))
    }

    static func displayDate(_ date: Date?) -> String {
        guard let date else { return "Fecha por confirmar" }
        return displayDateFormatter.string(from: date)
    }

    static func money(_ value: Double) -> String {
        currencyFormatter.string(from: NSNumber(value: value)) ?? "$\(String(format: "%.2f", value))"
    }

    static func timeLabel(start: Date?, end: Date?) -> String {
        guard let start else { return "" }
        if let end {
            return "\(timeFormatter.string(from: start)) - \(timeFormatter.string(from: end))"
        }
        return timeFormatter.string(from: start)
    }

    static func apiTime(_ value: Date?) -> String? {
        value.map { apiTimeFormatter.string(from: $0) }
    }

    static func parseTimeRange(_ label: String) -> (Date?, Date?) {
        let pieces = label.split(separator: "-").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
        guard let first = pieces.first, !first.isEmpty else { return (nil, nil) }
        let start = parseClock(first)
        let end = pieces.count > 1 ? parseClock(pieces[1]) : nil
        return (start, end)
    }

    private static func availabilityStatus(from value: String) -> ProviderAvailabilityStatus {
        switch value.lowercased() {
        case "reserved":
            return .reserved
        case "blocked":
            return .blocked
        default:
            return .available
        }
    }

    private static func nestedObject(_ json: [String: Any], keys: [String]) -> [String: Any]? {
        for key in keys {
            if let object = json[key] as? [String: Any] { return object }
            if let object = json[key] as? [AnyHashable: Any] {
                return Dictionary(uniqueKeysWithValues: object.compactMap { key, value in
                    guard let textKey = key as? String else { return nil }
                    return (textKey, value)
                })
            }
        }
        return nil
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

    private static func readDate(_ json: [String: Any], keys: [String]) -> Date? {
        let raw = readString(json, keys: keys)
        guard !raw.isEmpty else { return nil }
        if let iso = ISO8601DateFormatter().date(from: raw) { return iso }
        return apiDateFormatter.date(from: raw)
    }

    private static func parseClock(_ value: String) -> Date? {
        let normalized = value.count == 5 ? "\(value):00" : value
        guard let time = apiTimeFormatter.date(from: normalized) else { return nil }
        let timeComponents = Calendar.current.dateComponents([.hour, .minute, .second], from: time)
        return Calendar.current.date(bySettingHour: timeComponents.hour ?? 0, minute: timeComponents.minute ?? 0, second: timeComponents.second ?? 0, of: Date())
    }

    private static let apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let apiTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 2
        return formatter
    }()
}
