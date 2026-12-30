import Foundation

enum M3UParserError: LocalizedError {
    case invalidURL
    case downloadFailed
    case noChannelsFound

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid M3U playlist URL."
        case .downloadFailed: return "Could not download the M3U playlist."
        case .noChannelsFound: return "No playable streams were found in this M3U playlist."
        }
    }
}
