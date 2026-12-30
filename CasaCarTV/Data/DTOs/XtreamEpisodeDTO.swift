import Foundation

struct XtreamEpisodeDTO: Codable, Sendable {
    let id: FlexibleString
    let episodeNum: FlexibleInt?
    let title: FlexibleString?
    let containerExtension: FlexibleString?
    let season: FlexibleInt?
    let info: XtreamEpisodeMetadata?

    enum CodingKeys: String, CodingKey {
        case id, title, season, info
        case episodeNum = "episode_num"
        case containerExtension = "container_extension"
    }
}
