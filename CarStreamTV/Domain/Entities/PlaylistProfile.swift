import Foundation

struct PlaylistProfile: Codable, Identifiable, Hashable, Sendable {
    static let defaultUserAgent = "CarStreamTV/1.0 (iOS; AppleTV)"

    var id: UUID = UUID()
    var name: String
    var type: SourceType
    var serverURL: String
    var username: String
    var preferredLiveFormat: LiveStreamFormat = .m3u8
    var customUserAgent: String = PlaylistProfile.defaultUserAgent
    var lastSyncedAt: Date?
    var accountStatus: String?
    var expirationDate: Date?
    var maxConnections: Int?

    /// Password is stored in Keychain keyed by `id.uuidString`; kept out of plain JSON.
    var normalizedServerURL: String {
        var cleaned = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.lowercased().hasPrefix("http://") && !cleaned.lowercased().hasPrefix("https://") {
            cleaned = "http://" + cleaned
        }
        if let components = URLComponents(string: cleaned),
           let scheme = components.scheme,
           let host = components.host, !host.isEmpty {
            let lowerPath = components.path.lowercased()
            if lowerPath.contains("player_api.php") || lowerPath.contains("get.php") || lowerPath.contains("xmltv.php") {
                if let port = components.port {
                    return "\(scheme)://\(host):\(port)"
                }
                return "\(scheme)://\(host)"
            }
        }
        while cleaned.hasSuffix("/") {
            cleaned.removeLast()
        }
        return cleaned
    }
}
