import Foundation

enum SourceType: String, Codable, CaseIterable, Identifiable, Sendable {
    case xtream = "Xtream Codes"
    case m3u = "M3U Playlist"
    case demo = "Demo Streams"

    var id: String { rawValue }
}
