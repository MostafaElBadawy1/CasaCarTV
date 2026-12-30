import Foundation

struct SeriesSummary: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let playlistID: UUID
    let seriesID: String
    let name: String
    let categoryID: String
    let categoryName: String
    let coverURL: URL?
    let backdropURL: URL?
    let plot: String?
    let cast: String?
    let director: String?
    let genre: String?
    let releaseDate: String?
    let rating: String?
}
