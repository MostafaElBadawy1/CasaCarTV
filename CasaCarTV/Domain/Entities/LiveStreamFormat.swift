import Foundation

enum LiveStreamFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    case m3u8
    case ts

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .m3u8: return "HLS (.m3u8) — Recommended"
        case .ts: return "MPEG-TS (.ts)"
        }
    }
}
