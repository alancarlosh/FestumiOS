import Foundation

enum ClientOrderStatus: String, Codable, CaseIterable {
    case pendingProviderApproval = "pending_provider_approval"
    case pendingPayment = "pending_payment"
    case confirmed
    case inProgress = "in_progress"
    case completed
    case cancelled

    init(apiValue: String) {
        let normalized = apiValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "-", with: "_")

        switch normalized {
        case "pending_provider_approval", "pendingproviderapproval":
            self = .pendingProviderApproval
        case "confirmed":
            self = .confirmed
        case "in_progress", "inprogress":
            self = .inProgress
        case "completed":
            self = .completed
        case "cancelled", "canceled":
            self = .cancelled
        default:
            self = .pendingPayment
        }
    }

    var label: String {
        switch self {
        case .pendingProviderApproval:
            return "Pendiente de aprobacion"
        case .pendingPayment:
            return "Pendiente de pago"
        case .confirmed:
            return "Confirmada"
        case .inProgress:
            return "En proceso"
        case .completed:
            return "Completada"
        case .cancelled:
            return "Cancelada"
        }
    }

    var timelineCompletedSteps: Int {
        switch self {
        case .pendingProviderApproval, .pendingPayment, .cancelled:
            return 1
        case .confirmed:
            return 2
        case .inProgress:
            return 3
        case .completed:
            return 4
        }
    }

    var allowedTransitions: Set<ClientOrderStatus> {
        switch self {
        case .pendingProviderApproval, .pendingPayment:
            return [.confirmed, .cancelled]
        case .confirmed:
            return [.inProgress, .cancelled]
        case .inProgress:
            return [.completed, .cancelled]
        case .completed, .cancelled:
            return []
        }
    }

    func canTransition(to next: ClientOrderStatus) -> Bool {
        allowedTransitions.contains(next)
    }
}

struct ClientOrderItem: Identifiable, Equatable {
    let id: String
    let title: String
    let status: ClientOrderStatus
    let totalLabel: String
    let items: [ClientOrderLineItem]
    let totalCents: Int?
    let subtotalCents: Int?
    let serviceFeeCents: Int?
    let taxCents: Int?
    let currency: String?

    var resolvedTitle: String {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Pedido" : value
    }

    var resolvedTotalLabel: String {
        let value = totalLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty || value == "-" ? "Total por confirmar" : value
    }
}

struct ClientOrderLineItem: Identifiable, Equatable {
    var id: String { "\(serviceId)-\(productId ?? "")-\(selectedProductIds.joined(separator: ","))" }

    let serviceId: String
    let serviceName: String
    let productId: String?
    let productName: String?
    let unitPriceCents: Int?
    let totalItemCents: Int?
    let selectedProductIds: [String]
    let selectedProducts: [ClientOrderSelectedProduct]
}

struct ClientOrderSelectedProduct: Identifiable, Equatable {
    let id: String
    let name: String
    let unitPriceCents: Int?
}

enum ClientOrderMapper {
    static func mapOrders(from payload: Any?) throws -> [ClientOrderItem] {
        if let list = payload as? [[String: Any]] {
            return try list.map(mapOrder)
        }
        if let map = payload as? [String: Any] {
            for key in ["items", "orders", "results"] {
                if let list = map[key] as? [[String: Any]] {
                    return try list.map(mapOrder)
                }
            }
        }
        return []
    }

    static func mapCheckoutResponse(_ payload: Any?) throws -> ClientOrderItem {
        if let map = payload as? [String: Any] {
            if let order = map["order"] as? [String: Any] {
                return try mapOrder(order)
            }
            return try mapOrder(map)
        }
        throw APIError.invalidResponse
    }

    static func mapOrder(_ json: [String: Any]) throws -> ClientOrderItem {
        let totalLabel = resolveTotalLabel(json)
        let status = readString(json, keys: ["status", "request_status"])
        let title = readString(json, keys: ["title", "name", "service_name"])

        return ClientOrderItem(
            id: readString(json, keys: ["id", "order_id"]),
            title: title,
            status: ClientOrderStatus(apiValue: status),
            totalLabel: totalLabel,
            items: readLineItems(json),
            totalCents: readPositiveInt(json, keys: ["total_cents", "total_amount_cents", "total_price_cents", "amount_cents"]),
            subtotalCents: readPositiveInt(json, keys: ["subtotal_cents"]),
            serviceFeeCents: readPositiveInt(json, keys: ["service_fee_cents", "fee_cents"]),
            taxCents: readPositiveInt(json, keys: ["tax_cents"]),
            currency: readOptionalString(json, keys: ["currency"])
        )
    }

    static func fallbackTitle(for items: [ClientCartItem]) -> String {
        guard let first = items.first else { return "Pedido" }
        if items.count == 1 {
            return first.resolvedServiceName
        }
        return "\(first.resolvedServiceName) +\(items.count - 1) servicios"
    }

    static func estimatedTotalLabel(for items: [ClientCartItem]) -> String {
        let subtotal = items.reduce(0) { $0 + $1.lineTotalCents }
        let serviceFee = Int((Double(subtotal) * 0.05).rounded())
        let tax = Int((Double(subtotal + serviceFee) * 0.16).rounded())
        return FestumPriceFormatter.currency(cents: subtotal + serviceFee + tax)
    }

    static func looksInvalidTotalLabel(_ value: String) -> Bool {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return normalized.isEmpty || normalized == "-" || normalized == "0" || normalized == "$0" || normalized == "$0 mxn" || normalized == "$0.00 mxn" || normalized == "0 mxn"
    }

    private static func readLineItems(_ json: [String: Any]) -> [ClientOrderLineItem] {
        guard let list = json["items"] as? [[String: Any]] else { return [] }
        return list.map { item in
            let selectedProducts = (item["selected_products_snapshot"] as? [[String: Any]] ?? []).map {
                ClientOrderSelectedProduct(
                    id: readString($0, keys: ["id"]),
                    name: readString($0, keys: ["name"]),
                    unitPriceCents: readPositiveInt($0, keys: ["unit_price_cents"])
                )
            }

            return ClientOrderLineItem(
                serviceId: readString(item, keys: ["service_id"]),
                serviceName: readString(item, keys: ["service_name", "name"]),
                productId: readOptionalString(item, keys: ["product_id"]),
                productName: readOptionalString(item, keys: ["product_name"]),
                unitPriceCents: readPositiveInt(item, keys: ["unit_price_cents"]),
                totalItemCents: readPositiveInt(item, keys: ["total_item_cents"]),
                selectedProductIds: readStringList(item["selected_product_ids"]),
                selectedProducts: selectedProducts
            )
        }
    }

    private static func resolveTotalLabel(_ json: [String: Any]) -> String {
        let explicit = readString(json, keys: ["total_label", "totalLabel"])
        if !explicit.isEmpty && !looksInvalidTotalLabel(explicit) {
            return explicit
        }

        if let cents = readPositiveInt(json, keys: ["total_cents", "total_amount_cents", "total_price_cents", "amount_cents"]) {
            return FestumPriceFormatter.currency(cents: cents)
        }

        if let amount = readPositiveDouble(json, keys: ["total_amount", "total_price", "total"]) {
            return FestumPriceFormatter.currency(cents: Int((amount * 100).rounded()))
        }

        return explicit.isEmpty ? "-" : explicit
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

    private static func readOptionalString(_ json: [String: Any], keys: [String]) -> String? {
        let value = readString(json, keys: keys)
        return value.isEmpty ? nil : value
    }

    private static func readStringList(_ value: Any?) -> [String] {
        guard let list = value as? [Any] else { return [] }
        return list.map { String(describing: $0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private static func readPositiveInt(_ json: [String: Any], keys: [String]) -> Int? {
        for key in keys {
            guard let value = json[key] else { continue }
            if let intValue = value as? Int, intValue > 0 { return intValue }
            if let number = value as? NSNumber, number.intValue > 0 { return number.intValue }
            if let parsed = Int(String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)), parsed > 0 { return parsed }
        }
        return nil
    }

    private static func readPositiveDouble(_ json: [String: Any], keys: [String]) -> Double? {
        for key in keys {
            guard let value = json[key] else { continue }
            if let number = value as? NSNumber, number.doubleValue > 0 { return number.doubleValue }
            let text = String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
            if let parsed = Double(text), parsed > 0 { return parsed }
        }
        return nil
    }

}
