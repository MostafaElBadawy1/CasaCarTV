import Foundation

struct XtreamVODStreamDTO: Codable, Sendable {
    let num: FlexibleInt?
    let name: FlexibleString?
    let streamID: FlexibleInt
    let streamIcon: FlexibleString?
    let rating: FlexibleString?
    let categoryID: FlexibleString?
    let containerExtension: FlexibleString?
    let added: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case num, name, rating, added
        case streamID = "stream_id"
        case streamIcon = "stream_icon"
        case categoryID = "category_id"
        case containerExtension = "container_extension"
    }
}
