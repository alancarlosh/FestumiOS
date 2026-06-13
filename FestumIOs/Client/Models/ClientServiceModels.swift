import Foundation

struct ClientServiceItem: Identifiable, Equatable {
    let id: String
    let name: String
    let subtitle: String
    let description: String
    let priceLabel: String
    let unitPriceCents: Int
    let badge: String
    let products: [ClientServiceProduct]
    let imageKey: String
    let imageURL: String
    let galleryImageURLs: [String]
    let imageExpiresAt: Date?
    let displayNameShort: String?
    let displaySubtitleShort: String?

    var resolvedName: String {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Servicio sin nombre" : value
    }

    var resolvedSubtitle: String {
        let value = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Sin descripcion breve" : value
    }

    var resolvedPriceLabel: String {
        let value = priceLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty || Self.isQuoteOnlyLabel(value) {
            return unitPriceCents > 0 ? FestumPriceFormatter.startingAt(cents: unitPriceCents) : "Precio por definir"
        }
        return value
    }

    var cardName: String {
        displayNameShort ?? Self.truncate(resolvedName, maxCharacters: 26)
    }

    var cardSubtitle: String {
        displaySubtitleShort ?? Self.truncate(resolvedSubtitle, maxCharacters: 34)
    }

    private static func truncate(_ value: String, maxCharacters: Int) -> String {
        guard value.count > maxCharacters else { return value }
        let index = value.index(value.startIndex, offsetBy: maxCharacters - 1)
        return String(value[..<index]) + "..."
    }

    private static func isQuoteOnlyLabel(_ value: String) -> Bool {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return normalized == "cotiza" || normalized == "cotizar" || normalized == "precio por definir"
    }

}

struct ClientServiceProduct: Identifiable, Equatable {
    let id: String
    let serviceId: String
    let name: String
    let description: String
    let priceLabel: String
    let unitPriceCents: Int
    let category: String
    let imageKey: String
    let imageURL: String
    let imageExpiresAt: Date?
}
