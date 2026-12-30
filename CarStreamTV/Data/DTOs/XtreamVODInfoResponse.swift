import Foundation

struct XtreamVODInfoResponse: Codable, Sendable {
    let info: XtreamVODMetadata?
    let movieData: XtreamVODMovieData?

    enum CodingKeys: String, CodingKey {
        case info
        case movieData = "movie_data"
    }
}
