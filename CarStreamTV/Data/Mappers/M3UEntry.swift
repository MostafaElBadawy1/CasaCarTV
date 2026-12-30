import Foundation

/// What an M3U file says about the next stream before giving its address.
struct M3UEntry {
    private var title: String?
    private var logo: String?
    private var group = "General"
    private var guideID: String?
    private var headers: [String: String]

    init(userAgent: String) {
        headers = ["User-Agent": userAgent]
    }

    mutating func read(tag line: String) {
        if line.hasPrefix("#EXTINF:") {
            logo = Self.attribute("tvg-logo", in: line)
            group = Self.attribute("group-title", in: line)?.nilIfBlank ?? "General"
            guideID = Self.attribute("tvg-id", in: line)?.nilIfBlank
            let name = line.lastIndex(of: ",").flatMap { String(line[line.index(after: $0)...]).nilIfBlank }
            title = name ?? Self.attribute("tvg-name", in: line)?.nilIfBlank ?? "Stream"
        } else if let value = Self.option("http-user-agent", in: line) {
            headers["User-Agent"] = value
        } else if let value = Self.option("http-referrer", in: line) {
            headers["Referer"] = value
        }
    }

    /// Nil when the line isn't a web address.
    func item(address: String, number: Int, playlistID: UUID) -> MediaItem? {
        guard let url = URL(string: address), let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme) else { return nil }
        let path = url.path.lowercased()
        let isMovie = [".mp4", ".mkv", ".mov"].contains(where: path.hasSuffix) || path.contains("/movie/")
        return MediaItem(
            id: "m3u_\(playlistID.uuidString)_\(number)", playlistID: playlistID, kind: isMovie ? .movie : .live,
            title: title ?? "Channel \(number)", subtitle: group, categoryID: group, categoryName: group, streamURL: url,
            fallbackStreamURL: nil, logoURL: logo.flatMap(URL.init(string:)), backdropURL: nil, streamID: String(number),
            epgChannelID: guideID, rating: nil, year: nil, containerExtension: url.pathExtension.nilIfBlank,
            customHeaders: headers, seriesID: nil, seasonNumber: nil, episodeNumber: nil
        )
    }

    private static func option(_ name: String, in line: String) -> String? {
        let prefix = "#EXTVLCOPT:\(name)="
        guard line.lowercased().hasPrefix(prefix.lowercased()) else { return nil }
        return String(line.dropFirst(prefix.count))
    }

    private static func attribute(_ name: String, in line: String) -> String? {
        guard let start = line.range(of: "\(name)=\"", options: .caseInsensitive)?.upperBound,
              let end = line[start...].firstIndex(of: "\"") else { return nil }
        return String(line[start..<end])
    }
}
