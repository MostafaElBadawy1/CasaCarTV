import Foundation

struct MediaItem: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let playlistID: UUID
    let kind: MediaKind
    let title: String
    let subtitle: String?
    let categoryID: String
    let categoryName: String
    let streamURL: URL
    let fallbackStreamURL: URL?
    let logoURL: URL?
    let backdropURL: URL?
    let streamID: String
    let epgChannelID: String?
    let rating: String?
    let year: String?
    let containerExtension: String?
    let customHeaders: [String: String]?
    let seriesID: String?
    let seasonNumber: Int?
    let episodeNumber: Int?

    var isLive: Bool { kind == .live }
}
