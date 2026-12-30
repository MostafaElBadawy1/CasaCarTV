/// Anything in a playlist that can be filtered by category and searched by name.
protocol CatalogEntry: Identifiable, Sendable {
    var displayTitle: String { get }
    var categoryID: String { get }
    var categoryName: String { get }
}

extension MediaItem: CatalogEntry {
    var displayTitle: String { title }
}

extension SeriesSummary: CatalogEntry {
    var displayTitle: String { name }
}
