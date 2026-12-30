import Foundation

enum MediaKind: String, Codable, Hashable, CaseIterable, Sendable {
    case live
    case movie
    case episode

    var label: String {
        switch self {
        case .live: return "Live TV"
        case .movie: return "Movie"
        case .episode: return "Episode"
        }
    }
}
