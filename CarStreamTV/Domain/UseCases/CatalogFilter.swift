import Foundation

/// Narrows a playlist by category and search text.
enum CatalogFilter {
    static func apply<Entry: CatalogEntry>(_ entries: [Entry], categoryID: String?, query: String) -> [Entry] {
        let text = query.nilIfBlank
        guard categoryID != nil || text != nil else { return entries }
        return entries.filter { entry in
            (categoryID == nil || entry.categoryID == categoryID) && (text.map { matches(entry, text: $0) } ?? true)
        }
    }

    /// Ignores case and accents, so "beyonce" finds "Beyoncé".
    static func matches(_ entry: some CatalogEntry, text: String) -> Bool {
        entry.displayTitle.localizedStandardContains(text) || entry.categoryName.localizedStandardContains(text)
    }
}
