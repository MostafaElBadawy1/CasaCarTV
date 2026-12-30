import Foundation
@testable import CarStreamTV

/// Ready-made models for tests.
enum Sample {
    static let playlistID = UUID(uuidString: "11111111-1111-1111-1111-111111111111") ?? UUID()

    static func item(_ id: String, kind: MediaKind = .live, category: String = "1", categoryName: String = "News", playlistID: UUID = playlistID) -> MediaItem {
        MediaItem(
            id: id, playlistID: playlistID, kind: kind, title: id, subtitle: nil, categoryID: category, categoryName: categoryName,
            streamURL: URL(filePath: "/\(id)"), fallbackStreamURL: nil, logoURL: nil, backdropURL: nil, streamID: id, epgChannelID: nil,
            rating: nil, year: nil, containerExtension: nil, customHeaders: nil, seriesID: nil, seasonNumber: nil, episodeNumber: nil
        )
    }

    static func watched(_ item: MediaItem, position: Double = 100, duration: Double = 1000) -> WatchHistoryEntry {
        WatchHistoryEntry(id: item.id, item: item, lastWatchedAt: .now, positionSeconds: position, durationSeconds: duration)
    }

    static func profile(server: String = "http://example.test:8080") -> PlaylistProfile {
        PlaylistProfile(id: playlistID, name: "Home", type: .xtream, serverURL: server, username: "user name")
    }
}
