import Foundation

struct MediaCategory: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let kind: CategoryKind

    enum CategoryKind: String, Codable, Hashable, Sendable {
        case live
        case vod
        case series
    }
}
