import Foundation

struct XtreamEPGResponse: Codable, Sendable {
    let epgListings: [XtreamEPGListingDTO]?

    enum CodingKeys: String, CodingKey {
        case epgListings = "epg_listings"
    }
}
