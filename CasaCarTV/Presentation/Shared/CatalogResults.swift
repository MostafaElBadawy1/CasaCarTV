import SwiftUI

/// Filters a large list away from the main thread and hands the result to its content.
struct CatalogResults<Entry: CatalogEntry, Content: View>: View {
    private struct Request: Equatable {
        let version: Date
        let count: Int
        let categoryID: String?
        let query: String
    }

    let entries: [Entry]
    /// Changes whenever `entries` does. Cheaper to compare than the entries themselves.
    let version: Date
    let categoryID: String?
    let query: String
    @ViewBuilder let content: ([Entry]) -> Content

    @State private var filtered: [Entry]?

    var body: some View {
        content(filtered ?? entries)
            .task(id: Request(version: version, count: entries.count, categoryID: categoryID, query: query)) { await update() }
    }

    private func update() async {
        guard categoryID != nil || query.nilIfBlank != nil else {
            filtered = nil
            return
        }
        if query.nilIfBlank != nil {
            try? await Task.sleep(for: .milliseconds(200))
        }
        guard !Task.isCancelled else { return }
        let (entries, categoryID, query) = (entries, categoryID, query)
        let result = await Task.detached(priority: .userInitiated) {
            CatalogFilter.apply(entries, categoryID: categoryID, query: query)
        }.value
        if !Task.isCancelled { filtered = result }
    }
}
