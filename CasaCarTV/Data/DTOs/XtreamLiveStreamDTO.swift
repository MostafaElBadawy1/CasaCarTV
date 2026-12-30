import Foundation

struct XtreamLiveStreamDTO: Codable, Sendable {
    let num: FlexibleInt?
    let name: FlexibleString?
    let streamID: FlexibleInt
    let streamIcon: FlexibleString?
    let epgChannelID: FlexibleString?
    let categoryID: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case num, name
        case streamID = "stream_id"
        case streamIcon = "stream_icon"
        case epgChannelID = "epg_channel_id"
        case categoryID = "category_id"
    }
}
