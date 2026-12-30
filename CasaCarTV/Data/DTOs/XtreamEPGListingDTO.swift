import Foundation

struct XtreamEPGListingDTO: Codable, Sendable {
    let id: FlexibleString?
    let title: FlexibleString?
    let description: FlexibleString?
    let start: FlexibleString?
    let end: FlexibleString?
    let startTimestamp: FlexibleString?
    let stopTimestamp: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case id, title, description, start, end
        case startTimestamp = "start_timestamp"
        case stopTimestamp = "stop_timestamp"
    }
}
