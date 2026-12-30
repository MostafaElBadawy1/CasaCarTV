import SwiftUI

/// A category bar over a grid of posters that loads more as the user scrolls.
struct PosterGrid<Entry: CatalogEntry, Card: View>: View {
    private static var pageSize: Int { 90 }

    @EnvironmentObject private var store: AppStore
    let entries: [Entry]
    let categories: [MediaCategory]
    @Binding var categoryID: String?
    let query: String
    let emptyMessage: LocalizedStringKey
    @ViewBuilder let card: (Entry) -> Card

    @State private var limit = Self.pageSize

    private let columns = [
        GridItem(
            .adaptive(minimum: AppDimensions.posterMinWidth, maximum: AppDimensions.posterMaxWidth),
            spacing: AppDimensions.spaceM,
            alignment: .top
        )
    ]

    var body: some View {
        ScrollView {
            LazyVStack(spacing: AppDimensions.spaceM) {
                CategoryBar(categories: categories, selection: $categoryID)
                LazyVGrid(columns: columns, spacing: AppDimensions.spaceL) {
                    ForEach(entries.prefix(limit)) { card($0) }
                }
                .padding(.horizontal, AppDimensions.spaceL)
                LoadMoreTrigger(isNeeded: entries.count > limit) { limit += Self.pageSize }
            }
        }
        .refreshable { await store.syncActiveProfile() }
        .overlay {
            if entries.isEmpty, !store.isSyncing {
                if query.nilIfBlank == nil {
                    AppEmptyState(title: "Nothing here yet", message: emptyMessage)
                } else {
                    AppEmptyState(title: "No matches", message: "Check the spelling or choose another category.")
                }
            }
        }
        .onChange(of: categoryID) { limit = Self.pageSize }
        .onChange(of: query) { limit = Self.pageSize }
    }
}
