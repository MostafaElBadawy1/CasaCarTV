/// Finds channels, movies and series by name or category.
enum CatalogSearch {
    struct Results: Equatable, Sendable {
        var channels: [MediaItem] = []
        var movies: [MediaItem] = []
        var series: [SeriesSummary] = []

        var isEmpty: Bool { channels.isEmpty && movies.isEmpty && series.isEmpty }
    }

    /// Returns at most `limit` matches of each kind and stops looking once it has them.
    static func results(for query: String, in catalog: PlaylistCatalog, limit: Int) -> Results {
        guard let text = query.nilIfBlank else { return Results() }
        func first<Entry: CatalogEntry>(_ entries: [Entry]) -> [Entry] {
            Array(entries.lazy.filter { CatalogFilter.matches($0, text: text) }.prefix(limit))
        }
        return Results(channels: first(catalog.liveChannels), movies: first(catalog.movies), series: first(catalog.series))
    }
}
