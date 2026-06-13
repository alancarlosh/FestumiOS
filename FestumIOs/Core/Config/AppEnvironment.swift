import Foundation

enum AppEnvironment {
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
            return URL(string: "http://127.0.0.1:8000")!
        case .staging:
            return URL(string: "https://staging-api.example.com")!
        case .prod:
            return URL(string: "https://18.219.37.43")!
        }
    }
}
