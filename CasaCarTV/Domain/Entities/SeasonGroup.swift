import Foundation

struct SeasonGroup: Identifiable, Hashable, Sendable {
    let id: Int
    let seasonNumber: Int
    let title: String
    let episodes: [MediaItem]
}
