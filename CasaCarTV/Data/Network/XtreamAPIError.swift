import Foundation

enum XtreamAPIError: LocalizedError {
    case invalidURL
    case authenticationFailed(String)
    case httpError(Int)
    case decodingFailed(String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL. Include host and port (e.g. http://example.com:8080)."
        case .authenticationFailed(let reason):
            return "Authentication failed: \(reason)"
        case .httpError(let code):
            return "Server returned HTTP \(code)."
        case .decodingFailed(let detail):
            return "Could not parse server response: \(detail)"
        case .emptyResponse:
            return "Server returned an empty response."
        }
    }
}
