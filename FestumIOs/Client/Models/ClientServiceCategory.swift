import Foundation

enum ClientServiceCategory: String, CaseIterable, Identifiable {
    case socialHalls = "salones-sociales"
    case furniture = "mobiliario"
    case banquets = "banquetes"
    case dj
    case decoration = "decoracion"
    case photography = "fotografia"
    case entertainment = "entretenimiento"
    case uncategorized = "otros"

    var id: String { rawValue }
    var slug: String { rawValue }

    var title: String {
        switch self {
        case .socialHalls: return "Salones sociales"
        case .furniture: return "Mobiliario"
        case .banquets: return "Banquetes"
        case .dj: return "Musica / DJ"
        case .decoration: return "Decoracion"
        case .photography: return "Fotografia y video"
        case .entertainment: return "Entretenimiento"
        case .uncategorized: return "Otros"
        }
    }

    var systemImage: String {
        switch self {
        case .socialHalls: return "building.2"
        case .furniture: return "chair"
        case .banquets: return "fork.knife"
        case .dj: return "music.note"
        case .decoration: return "sparkles"
        case .photography: return "camera"
        case .entertainment: return "theatermasks"
        case .uncategorized: return "square.grid.2x2"
        }
    }

    init?(slug: String) {
        self.init(rawValue: slug)
    }
}
