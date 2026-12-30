import Foundation

/// Reads M3U playlists into a catalog.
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
        var entry = M3UEntry(userAgent: profile.customUserAgent)
        var items: [MediaItem] = []
        for line in content.components(separatedBy: .newlines).lazy.map({ $0.trimmingCharacters(in: .whitespaces) }) where !line.isEmpty {
            if line.hasPrefix("#") {
                entry.read(tag: line)
                continue
            }
            if let item = entry.item(address: line, number: items.count + 1, playlistID: profile.id) {
                items.append(item)
            }
            entry = M3UEntry(userAgent: profile.customUserAgent)
        }
        guard !items.isEmpty else { throw M3UParserError.noChannelsFound }

        let live = items.filter(\.isLive)
        let movies = items.filter { !$0.isLive }
        return PlaylistCatalog(
            playlistID: profile.id,
            syncedAt: Date(),
            liveCategories: categories(of: live, kind: .live),
            liveChannels: live,
            vodCategories: categories(of: movies, kind: .vod),
            movies: movies,
            seriesCategories: [],
            series: []
        )
    }

    /// Categories in the order the playlist first mentions them.
    private static func categories(of items: [MediaItem], kind: MediaCategory.CategoryKind) -> [MediaCategory] {
        var seen = Set<String>()
        return items.map(\.categoryName).filter { seen.insert($0).inserted }.map { MediaCategory(id: $0, name: $0, kind: kind) }
    }
}
