import Foundation

struct ProviderServiceItem: Identifiable, Equatable {
    let id: String
    let category: String
    let name: String
    let subtitle: String
    let description: String
    let unitPriceCents: Int
    let priceLabel: String
    let badge: String
    let status: String
    let imageURL: String

    var resolvedName: String {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Servicio sin nombre" : value
    }

    var resolvedSubtitle: String {
        let value = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty { return value }
        return description.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var normalizedStatus: String {
        switch status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "active", "published", "activo", "publicado":
            return "published"
        case "inactive", "inactivo":
            return "inactive"
        default:
            return "draft"
        }
    }

    var isPublished: Bool { normalizedStatus == "published" }

    var statusLabel: String {
        switch normalizedStatus {
        case "published": return "Publicado"
        case "inactive": return "Inactivo"
        default: return "Borrador"
        }
    }

    var resolvedPriceLabel: String {
        let label = priceLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        if !label.isEmpty { return label }
        if unitPriceCents > 0 {
            return FestumPriceFormatter.currency(cents: unitPriceCents)
        }
        return "Precio por definir"
    }
}

struct ProviderProductItem: Identifiable, Equatable {
    let id: String
    let serviceId: String
    let providerId: String
    let category: String
    let name: String
    let description: String
    let price: Double
    let pricingUnit: String
    let status: String
    let imageURL: String

    var resolvedName: String {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Producto sin nombre" : value
    }

    var normalizedStatus: String {
        switch status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "active", "published", "activo", "publicado":
            return "published"
        case "inactive", "inactivo":
            return "inactive"
        default:
            return "draft"
        }
    }

    var statusLabel: String {
        switch normalizedStatus {
        case "published": return "Publicado"
        case "inactive": return "Inactivo"
        default: return "Borrador"
        }
    }

    var priceLabel: String {
        guard price > 0 else { return "Precio por definir" }
        let amount = FestumPriceFormatter.currency(cents: Int((price * 100).rounded()))
        let unit = pricingUnit.trimmingCharacters(in: .whitespacesAndNewlines)
        return unit.isEmpty ? amount : "\(amount) \(unit)"
    }
}

struct ProviderServicesResponse: Equatable {
    let items: [ProviderServiceItem]
    let total: Int
}

struct ProviderProductsResponse: Equatable {
    let items: [ProviderProductItem]
    let total: Int
}

enum ProviderServiceMapper {
    static func mapServices(_ payload: Any) throws -> ProviderServicesResponse {
        guard let json = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }
        let itemsRaw = readList(json, keys: ["items", "services", "results"])
        let items = itemsRaw.map(mapService)
        return ProviderServicesResponse(items: items, total: readInt(json, keys: ["total"]) == 0 ? items.count : readInt(json, keys: ["total"]))
    }

    static func mapProducts(_ payload: Any) throws -> ProviderProductsResponse {
        guard let json = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }
        let itemsRaw = readList(json, keys: ["items", "products", "results"])
        let items = itemsRaw.map(mapProduct)
        return ProviderProductsResponse(items: items, total: readInt(json, keys: ["total"]) == 0 ? items.count : readInt(json, keys: ["total"]))
    }

    static func mapServicePayload(_ json: [String: Any]) -> ProviderServiceItem {
        mapService(unwrapItem(json, preferredKeys: ["service", "item", "data"]))
    }

    static func mapProductPayload(_ json: [String: Any]) -> ProviderProductItem {
        mapProduct(unwrapItem(json, preferredKeys: ["product", "item", "data"]))
    }

    static func mapService(_ json: [String: Any]) -> ProviderServiceItem {
        ProviderServiceItem(
            id: readString(json, keys: ["id"]),
            category: readString(json, keys: ["category"]),
            name: readString(json, keys: ["name", "title"]),
            subtitle: readString(json, keys: ["subtitle"]),
            description: readString(json, keys: ["description"]),
            unitPriceCents: readInt(json, keys: ["unit_price_cents", "unitPriceCents"]),
            priceLabel: readString(json, keys: ["price_label", "priceLabel"]),
            badge: readString(json, keys: ["badge"]),
            status: readString(json, keys: ["status"]),
            imageURL: ImageURLResolver.resolve(
                from: json,
                useCase: .list,
                directKeys: ["main_image_url", "image_url", "asset_url", "url"],
                objectKeys: ["main_image", "image", "asset"],
                listKeys: ["images", "gallery_images", "service_images", "image_urls"]
            )
        )
    }

    static func mapProduct(_ json: [String: Any]) -> ProviderProductItem {
        ProviderProductItem(
            id: readString(json, keys: ["id"]),
            serviceId: readString(json, keys: ["service_id", "serviceId"]),
            providerId: readString(json, keys: ["provider_id", "providerId"]),
            category: readString(json, keys: ["category"]),
            name: readString(json, keys: ["name", "title"]),
            description: readString(json, keys: ["description"]),
            price: readDouble(json, keys: ["price"]),
            pricingUnit: readString(json, keys: ["pricing_unit", "pricingUnit"]),
            status: readString(json, keys: ["status"]),
            imageURL: ImageURLResolver.resolve(
                from: json,
                useCase: .list,
                directKeys: ["main_image_url", "image_url", "asset_url", "url"],
                objectKeys: ["main_image", "image", "asset"],
                listKeys: ["images", "gallery_images", "product_images", "image_urls"]
            )
        )
    }

    private static func unwrapItem(_ json: [String: Any], preferredKeys: [String]) -> [String: Any] {
        if !readString(json, keys: ["id"]).isEmpty {
            return json
        }

        for key in preferredKeys {
            if let object = json[key] as? [String: Any] {
                if key == "data", readString(object, keys: ["id"]).isEmpty {
                    for nestedKey in ["service", "product", "item"] {
                        if let nested = object[nestedKey] as? [String: Any] {
                            return nested
                        }
                    }
                }
                return object
            }
        }

        return json
    }

    private static func readList(_ json: [String: Any], keys: [String]) -> [[String: Any]] {
        for key in keys {
            if let values = json[key] as? [[String: Any]] {
                return values
            }
            if let values = json[key] as? [Any] {
                return values.compactMap { item in
                    if let dict = item as? [String: Any] { return dict }
                    return nil
                }
            }
        }
        return []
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

    private static func readDouble(_ json: [String: Any], keys: [String]) -> Double {
        for key in keys {
            guard let value = json[key] else { continue }
            if let doubleValue = value as? Double { return doubleValue }
            if let number = value as? NSNumber { return number.doubleValue }
            if let parsed = Double(String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)) {
                return parsed
            }
        }
        return 0
    }
}


enum ProviderServiceCategory: String, CaseIterable, Identifiable, Equatable {
    case dj
    case banquet
    case furniture
    case venue
    case decoration
    case photography
    case entertainment

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dj: return "Musica / DJ"
        case .banquet: return "Banquetes / Catering"
        case .furniture: return "Alquiler de mobiliario"
        case .venue: return "Salones / Espacios"
        case .decoration: return "Decoracion"
        case .photography: return "Fotografia y video"
        case .entertainment: return "Entretenimiento"
        }
    }

    var apiValue: String {
        switch self {
        case .venue: return "salones-sociales"
        case .furniture: return "mobiliario"
        case .banquet: return "banquetes"
        case .dj: return "dj"
        case .decoration: return "decoration"
        case .photography: return "photography"
        case .entertainment: return "entertainment"
        }
    }

    var defaultBadge: String {
        switch self {
        case .venue: return "Espacio"
        case .furniture: return "Renta"
        case .banquet: return "Catering"
        case .dj: return "Musica"
        case .decoration: return "Decoracion"
        case .photography: return "Foto y video"
        case .entertainment: return "Show"
        }
    }

    static func fromAPIValue(_ value: String) -> ProviderServiceCategory {
        switch value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "salones-sociales", "venue":
            return .venue
        case "mobiliario", "furniture", "equipment":
            return .furniture
        case "banquetes", "banquet":
            return .banquet
        case "decoracion", "decoration":
            return .decoration
        case "fotografia", "photography":
            return .photography
        case "entretenimiento", "entertainment":
            return .entertainment
        default:
            return .dj
        }
    }
}

struct ProviderServiceUpsertRequest: Encodable {
    let category: String
    let name: String
    let subtitle: String
    let description: String
    let unitPriceCents: Int
    let priceLabel: String
    let badge: String
    let mainImageKey: String
    let imageKeys: [String]
}

struct ProviderProductUpsertRequest: Encodable {
    let category: String?
    let name: String
    let description: String
    let price: Double
    let pricingUnit: String
    let details: [String: JSONValue]?
    let inclusions: [String: Bool]?
    let policies: [String: Bool]?
}

enum JSONValue: Encodable, Equatable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value): try container.encode(value)
        case .int(let value): try container.encode(value)
        case .double(let value): try container.encode(value)
        case .bool(let value): try container.encode(value)
        }
    }
}
