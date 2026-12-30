import Foundation

struct PlaylistCatalog: Codable, Sendable {
    var playlistID: UUID
    var syncedAt: Date
    var liveCategories: [MediaCategory]
    var liveChannels: [MediaItem]
    var vodCategories: [MediaCategory]
    var movies: [MediaItem]
    var seriesCategories: [MediaCategory]
    var series: [SeriesSummary]

    static func empty(for playlistID: UUID) -> PlaylistCatalog {
        PlaylistCatalog(
            playlistID: playlistID,
            syncedAt: .distantPast,
            liveCategories: [],
            liveChannels: [],
            vodCategories: [],
            movies: [],
            seriesCategories: [],
            series: []
        )
    }
}
