import Foundation

enum ClientServiceMapper {
    static func mapService(
        _ json: [String: Any],
        imageUseCase: ResolvedImageUseCase = .detail,
        productImageUseCase: ResolvedImageUseCase = .list
    ) -> ClientServiceItem {
        let rawName = readString(json, keys: ["name", "title", "service_name"])
        let rawSubtitle = readString(json, keys: ["subtitle", "short_subtitle", "summary"])
        let rawDescription = readString(json, keys: ["description", "details", "long_description"])
        let rawPriceLabel = readString(json, keys: ["price_label", "priceLabel", "starting_price_label", "formatted_price"])
        let rawUnitPriceCents = readInt(json, keys: ["unit_price_cents", "unitPriceCents", "price_cents", "min_price_cents", "amount_cents"])
        let rawPrice = readDouble(json, keys: ["price", "amount"])

        var resolvedName = rawName
        if looksLikePriceHint(resolvedName), !readString(json, keys: ["title"]).isEmpty {
            resolvedName = readString(json, keys: ["title"])
        }
        if looksLikePriceHint(resolvedName), !rawSubtitle.isEmpty, !looksLikePriceHint(rawSubtitle) {
            resolvedName = rawSubtitle
        }

        let imagePayload = json["image"] as? [String: Any]
        let imageKey = readString(imagePayload ?? json, keys: ["key", "image_key"])
        let imageURL = ImageURLResolver.resolve(
            from: json,
            useCase: imageUseCase,
            directKeys: ["main_image_url", "image_url", "imageUrl", "asset_url", "url"],
            objectKeys: ["main_image", "image", "asset"],
            listKeys: ["images", "image_urls"]
        )
        let galleryURLs = Array(NSOrderedSet(array: [imageURL].filter { !$0.isEmpty } + ImageURLResolver.resolveList(from: json, useCase: imageUseCase, listKeys: ["images", "image_urls"]))) as? [String] ?? []
        let products = (json["products"] as? [[String: Any]] ?? []).map {
            mapProduct($0, imageUseCase: productImageUseCase)
        }

        return ClientServiceItem(
            id: readString(json, keys: ["id"]),
            name: resolvedName,
            subtitle: rawSubtitle,
            description: rawDescription,
            priceLabel: rawPriceLabel,
            unitPriceCents: rawUnitPriceCents > 0 ? rawUnitPriceCents : (rawPrice > 0 ? Int((rawPrice * 100).rounded()) : 0),
            badge: readString(json, keys: ["badge"]),
            products: products,
            imageKey: imageKey,
            imageURL: imageURL,
            galleryImageURLs: galleryURLs,
            imageExpiresAt: readDate(imagePayload ?? json, keys: ["expires_at", "expiresAt", "image_expires_at", "imageExpiresAt"]),
            displayNameShort: readOptionalString(json, keys: ["short_title"]),
            displaySubtitleShort: readOptionalString(json, keys: ["short_subtitle"])
        )
    }

    static func mapProduct(_ json: [String: Any], imageUseCase: ResolvedImageUseCase = .list) -> ClientServiceProduct {
        let imagePayload = json["image"] as? [String: Any]
        let unitPriceCents = readInt(json, keys: ["unit_price_cents", "price_cents"])
        let price = readDouble(json, keys: ["price", "amount"])
        let resolvedCents = unitPriceCents > 0 ? unitPriceCents : Int((price * 100).rounded())
        let explicitPriceLabel = readString(json, keys: ["price_label"])

        return ClientServiceProduct(
            id: readString(json, keys: ["id"]),
            serviceId: readString(json, keys: ["service_id", "serviceId"]),
            name: readString(json, keys: ["name"]),
            description: readString(json, keys: ["description"]),
            priceLabel: explicitPriceLabel.isEmpty ? buildProductPriceLabel(cents: resolvedCents, pricingUnit: readString(json, keys: ["pricing_unit"])) : explicitPriceLabel,
            unitPriceCents: resolvedCents,
            category: readString(json, keys: ["category"]),
            imageKey: readString(imagePayload ?? json, keys: ["key", "image_key"]),
            imageURL: ImageURLResolver.resolve(from: json, useCase: imageUseCase, directKeys: ["main_image_url", "image_url", "url"], objectKeys: ["main_image", "image"], listKeys: ["images", "image_urls"]),
            imageExpiresAt: readDate(imagePayload ?? json, keys: ["expires_at", "image_expires_at"])
        )
    }

    static func extractList(_ value: Any?) -> [[String: Any]] {
        if let list = value as? [[String: Any]] {
            return list
        }
        if let map = value as? [String: Any] {
            for key in ["items", "services", "results"] {
                if let list = map[key] as? [[String: Any]] {
                    return list
                }
            }
        }
        return []
    }

    static func readString(_ json: [String: Any], keys: [String]) -> String {
        for key in keys {
            guard let value = json[key] else { continue }
            let text = String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty, text.lowercased() != "null" { return text }
        }
        return ""
    }

    private static func readOptionalString(_ json: [String: Any], keys: [String]) -> String? {
        let value = readString(json, keys: keys)
        return value.isEmpty ? nil : value
    }

    private static func readInt(_ json: [String: Any], keys: [String]) -> Int {
        for key in keys {
            guard let value = json[key] else { continue }
            if let intValue = value as? Int { return intValue }
            if let number = value as? NSNumber { return number.intValue }
            if let parsed = Int(String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)) { return parsed }
        }
        return 0
    }

    private static func readDouble(_ json: [String: Any], keys: [String]) -> Double {
        for key in keys {
            guard let value = json[key] else { continue }
            if let number = value as? NSNumber { return number.doubleValue }
            let text = String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
            if let parsed = Double(text) { return parsed }
        }
        return 0
    }

    private static func readDate(_ json: [String: Any], keys: [String]) -> Date? {
        let value = readString(json, keys: keys)
        guard !value.isEmpty else { return nil }
        return ISO8601DateFormatter().date(from: value)
    }

    private static func looksLikePriceHint(_ value: String) -> Bool {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return normalized == "cotiza" || normalized == "cotizar" || normalized == "precio por definir" || normalized.hasPrefix("desde ") || normalized.contains("mxn") || normalized.contains("$")
    }

    private static func buildProductPriceLabel(cents: Int, pricingUnit: String) -> String {
        guard cents > 0 else { return "Precio por definir" }
        let amount = Double(cents) / 100.0
        let value = amount.rounded() == amount ? String(format: "%.0f", amount) : String(format: "%.2f", amount)
        let unit = pricingUnit.trimmingCharacters(in: .whitespacesAndNewlines)
        return unit.isEmpty ? "$\(value)" : "$\(value) \(unit)"
    }
}
