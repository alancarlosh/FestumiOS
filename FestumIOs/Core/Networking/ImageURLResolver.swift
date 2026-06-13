import Foundation

enum ResolvedImageUseCase {
    case list
    case detail
    case original
}

enum ImageURLResolver {
    static func resolve(
        from json: [String: Any],
        useCase: ResolvedImageUseCase,
        directKeys: [String] = ["main_image_url", "image_url", "logo_url", "asset_url", "avatar_url", "url"],
        objectKeys: [String] = ["main_image", "image", "logo", "asset", "avatar"],
        listKeys: [String] = ["images", "image_urls", "photos", "photo_urls"]
    ) -> String {
        for key in objectKeys {
            guard let payload = json[key] as? [String: Any] else { continue }
            let value = resolveVariantURL(from: payload, useCase: useCase)
            if !value.isEmpty { return value }
        }

        for key in directKeys {
            let value = normalize(json[key])
            if !value.isEmpty { return value }
        }

        return resolveList(from: json, useCase: useCase, listKeys: listKeys).first ?? ""
    }

    static func resolveList(
        from json: [String: Any],
        useCase: ResolvedImageUseCase,
        listKeys: [String] = ["images", "image_urls", "photos", "photo_urls"]
    ) -> [String] {
        var resolved: [String] = []

        for key in listKeys {
            guard let rawList = json[key] as? [Any] else { continue }

            for item in rawList {
                if let value = item as? String {
                    let normalized = normalize(value)
                    if !normalized.isEmpty { resolved.append(normalized) }
                    continue
                }

                guard let payload = item as? [String: Any] else { continue }
                let value = resolveVariantURL(from: payload, useCase: useCase)
                if !value.isEmpty { resolved.append(value) }
            }
        }

        return Array(NSOrderedSet(array: resolved)) as? [String] ?? resolved
    }

    static func resolveAPIAssetURL(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        if let url = URL(string: trimmed), url.scheme != nil, url.host != nil {
            return trimmed
        }

        if trimmed.hasPrefix("data:") || trimmed.hasPrefix("file:") {
            return trimmed
        }

        let base = AppEnvironment.apiBaseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let path = trimmed.hasPrefix("/") ? trimmed : "/\(trimmed)"
        return base + path
    }

    private static func resolveVariantURL(from payload: [String: Any], useCase: ResolvedImageUseCase) -> String {
        let variantKeys: [String]
        switch useCase {
        case .list:
            variantKeys = ["thumb_url", "thumbnail_url", "medium_url", "url", "image_url", "asset_url"]
        case .detail:
            variantKeys = ["medium_url", "url", "original_url", "image_url", "asset_url", "thumb_url"]
        case .original:
            variantKeys = ["original_url", "url", "medium_url", "image_url", "asset_url"]
        }

        for key in variantKeys {
            let value = normalize(payload[key])
            if !value.isEmpty { return value }
        }

        return resolve(from: payload, useCase: useCase, objectKeys: ["image", "asset", "main_image"], listKeys: ["images", "image_urls"])
    }

    private static func normalize(_ raw: Any?) -> String {
        guard let raw else { return "" }
        let value = String(describing: raw).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.lowercased() != "null" else { return "" }
        return resolveAPIAssetURL(value)
    }
}
