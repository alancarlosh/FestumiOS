import Foundation

enum AccountRole: String, Codable, CaseIterable, Identifiable {
    case client
    case provider

    var id: String { rawValue }

    var title: String {
        switch self {
        case .client:
            return "Cliente"
        case .provider:
            return "Proveedor"
        }
    }
}
