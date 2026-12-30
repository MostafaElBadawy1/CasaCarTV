import Foundation

struct XtreamVODMovieData: Codable, Sendable {
    let streamID: FlexibleInt?
    let containerExtension: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case streamID = "stream_id"
        case containerExtension = "container_extension"
    }
}
