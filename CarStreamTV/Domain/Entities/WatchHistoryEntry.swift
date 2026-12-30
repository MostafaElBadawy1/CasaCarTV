import Foundation

struct WatchHistoryEntry: Codable, Identifiable, Hashable, Sendable {
    let id: String // matches MediaItem.id
    let item: MediaItem
    var lastWatchedAt: Date
    var positionSeconds: Double
    var durationSeconds: Double

    var progress: Double {
        guard durationSeconds > 10 else { return 0 }
        return min(max(positionSeconds / durationSeconds, 0), 1)
    }
}
