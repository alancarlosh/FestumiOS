import Foundation

enum AppEnvironment {
    private static let backendURL = URL(string: "https://festumapi.onrender.com")!

    enum Kind: String {
        case dev
        case staging
        case prod
    }

    static var kind: Kind {
        guard
            let rawValue = Bundle.main.object(forInfoDictionaryKey: "APP_ENV") as? String,
            !rawValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            #if DEBUG
            return .dev
            #else
            return .prod
            #endif
        }
        let value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return Kind(rawValue: value) ?? .dev
    }

    static var apiBaseURL: URL {
        if let override = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
           let url = URL(string: override),
           !override.isEmpty {
            return url
        }

        switch kind {
        case .dev:
            return backendURL
        case .staging:
            return backendURL
        case .prod:
            return backendURL
        }
    }
}
