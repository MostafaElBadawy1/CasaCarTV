import Foundation

struct VODDetails: Hashable, Sendable {
    let item: MediaItem
    let plot: String?
    let cast: String?
    let director: String?
    let genre: String?
    let duration: String?
    let releaseDate: String?
    let rating: String?
    let backdropURL: URL?
}
