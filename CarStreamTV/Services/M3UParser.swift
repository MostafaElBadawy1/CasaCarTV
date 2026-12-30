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

struct M3UParser {
    static func fetchAndParse(profile: PlaylistProfile) async throws -> PlaylistCatalog {
        guard let url = URL(string: profile.normalizedServerURL) else {
            throw M3UParserError.invalidURL
        }
        var request = URLRequest(url: url)
        request.setValue(profile.customUserAgent, forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw M3UParserError.downloadFailed
        }
        guard let content = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            throw M3UParserError.downloadFailed
        }
        return try parse(content: content, profile: profile)
    }

    static func parse(content: String, profile: PlaylistProfile) throws -> PlaylistCatalog {
        let lines = content.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        var liveChannels: [MediaItem] = []
        var movies: [MediaItem] = []
        var liveGroupOrder: [String] = []
        var vodGroupOrder: [String] = []
        var liveGroupSet: Set<String> = []
        var vodGroupSet: Set<String> = []

        var pendingTitle: String?
        var pendingLogo: String?
        var pendingGroup: String?
        var pendingTvgID: String?
        var pendingHeaders: [String: String] = ["User-Agent": profile.customUserAgent]
        var indexCounter = 0

        for line in lines {
            if line.isEmpty { continue }

            if line.hasPrefix("#EXTINF:") {
                pendingLogo = extractAttribute(named: "tvg-logo", from: line)
                pendingGroup = extractAttribute(named: "group-title", from: line)?.nilIfBlank ?? "General"
                pendingTvgID = extractAttribute(named: "tvg-id", from: line)?.nilIfBlank
                if let commaIdx = line.lastIndex(of: ",") {
                    let afterComma = String(line[line.index(after: commaIdx)...]).trimmingCharacters(in: .whitespaces)
                    pendingTitle = afterComma.nilIfBlank ?? extractAttribute(named: "tvg-name", from: line) ?? "Stream"
                } else {
                    pendingTitle = extractAttribute(named: "tvg-name", from: line) ?? "Stream"
                }
            } else if line.hasPrefix("#EXTVLCOPT:") {
                let opt = String(line.dropFirst("#EXTVLCOPT:".count))
                if opt.lowercased().hasPrefix("http-user-agent=") {
                    pendingHeaders["User-Agent"] = String(opt.dropFirst("http-user-agent=".count))
                } else if opt.lowercased().hasPrefix("http-referrer=") {
                    pendingHeaders["Referer"] = String(opt.dropFirst("http-referrer=".count))
                }
            } else if !line.hasPrefix("#") {
                guard let url = URL(string: line), let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
                    pendingTitle = nil
                    pendingHeaders = ["User-Agent": profile.customUserAgent]
                    continue
                }

                indexCounter += 1
                let group = pendingGroup ?? "General"
                let title = pendingTitle ?? "Channel \(indexCounter)"
                let lowerPath = url.path.lowercased()
                let isVOD = lowerPath.hasSuffix(".mp4") || lowerPath.hasSuffix(".mkv") || lowerPath.hasSuffix(".mov") || lowerPath.contains("/movie/")

                let item = MediaItem(
                    id: "m3u_\(profile.id.uuidString)_\(indexCounter)",
                    playlistID: profile.id,
                    kind: isVOD ? .movie : .live,
                    title: title,
                    subtitle: group,
                    categoryID: group,
                    categoryName: group,
                    streamURL: url,
                    fallbackStreamURL: nil,
                    logoURL: pendingLogo.flatMap { URL(string: $0) },
                    backdropURL: nil,
                    streamID: String(indexCounter),
                    epgChannelID: pendingTvgID,
                    rating: nil,
                    year: nil,
                    containerExtension: url.pathExtension.nilIfBlank,
                    customHeaders: pendingHeaders,
                    seriesID: nil,
                    seasonNumber: nil,
                    episodeNumber: nil
                )

                if isVOD {
                    movies.append(item)
                    if vodGroupSet.insert(group).inserted { vodGroupOrder.append(group) }
                } else {
                    liveChannels.append(item)
                    if liveGroupSet.insert(group).inserted { liveGroupOrder.append(group) }
                }

                pendingTitle = nil
                pendingLogo = nil
                pendingGroup = nil
                pendingTvgID = nil
                pendingHeaders = ["User-Agent": profile.customUserAgent]
            }
        }

        guard !liveChannels.isEmpty || !movies.isEmpty else {
            throw M3UParserError.noChannelsFound
        }

        let liveCategories = liveGroupOrder.map { MediaCategory(id: $0, name: $0, kind: .live) }
        let vodCategories = vodGroupOrder.map { MediaCategory(id: $0, name: $0, kind: .vod) }

        return PlaylistCatalog(
            playlistID: profile.id,
            syncedAt: Date(),
            liveCategories: liveCategories,
            liveChannels: liveChannels,
            vodCategories: vodCategories,
            movies: movies,
            seriesCategories: [],
            series: []
        )
    }

    private static func extractAttribute(named name: String, from line: String) -> String? {
        let pattern = "\(name)=\"([^\"]*)\""
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return nil
        }
        let range = NSRange(line.startIndex..., in: line)
        guard let match = regex.firstMatch(in: line, options: [], range: range),
              let valueRange = Range(match.range(at: 1), in: line) else {
            return nil
        }
        return String(line[valueRange])
    }
}
