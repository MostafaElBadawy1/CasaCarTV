import Foundation

struct XtreamEpisodeMetadata: Codable, Sendable {
    let movieImage: FlexibleString?
    let plot: FlexibleString?
    let duration: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case plot, duration
        case movieImage = "movie_image"
    }
}
