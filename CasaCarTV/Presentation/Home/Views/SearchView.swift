import SwiftUI

/// Searches channels, movies and series at once.
struct SearchView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(AppRouter.self) private var router
    @State private var query = ""
    @State private var isSearching = true
    @State private var results = CatalogSearch.Results()
    @State private var selectedMovie: MediaItem?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                mediaSection("Channels", items: results.channels) { router.play($0, in: results.channels) }
                mediaSection("Movies", items: results.movies) { selectedMovie = $0 }
                if !results.series.isEmpty {
                    AppSectionHeader(title: "Series")
                    ForEach(results.series) { show in
                        NavigationLink(value: HomeRoute.series(show)) {
                            AppMediaRow(title: show.name, detail: show.categoryName, artworkURL: show.coverURL, placeholder: "tv.fill") {}
                                .allowsHitTesting(false)
                        }
                        .buttonStyle(PressableStyle())
                    }
                    .padding(.horizontal, AppDimensions.spaceL)
                }
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .background(AppColors.background)
        .overlay {
            if results.isEmpty { emptyState }
        }
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, isPresented: $isSearching, placement: .navigationBarDrawer(displayMode: .always), prompt: "Channels, movies, series")
        .autocorrectionDisabled()
        .task(id: query) { await search() }
        .sheet(item: $selectedMovie) { MovieDetailView(movie: $0, queue: results.movies) }
    }

    @ViewBuilder private var emptyState: some View {
        if query.nilIfBlank == nil {
            AppEmptyState(title: "Find something to watch", message: "Search by name or category.")
        } else {
            AppEmptyState(title: "No matches", message: "Check the spelling or try a shorter word.")
        }
    }

    @ViewBuilder
    private func mediaSection(_ title: LocalizedStringKey, items: [MediaItem], open: @escaping (MediaItem) -> Void) -> some View {
        if !items.isEmpty {
            AppSectionHeader(title: title)
            ForEach(items) { item in
                AppMediaRow(
                    title: item.title,
                    detail: item.categoryName,
                    artworkURL: item.logoURL,
                    placeholder: item.isLive ? "tv.fill" : "film.fill",
                    isPlaying: router.playingItemID == item.id
                ) { open(item) }
            }
            .padding(.horizontal, AppDimensions.spaceL)
        }
    }

    /// Waits for a pause in typing, then searches off the main thread.
    private func search() async {
        try? await Task.sleep(for: .milliseconds(200))
        guard !Task.isCancelled else { return }
        let (query, catalog) = (query, store.catalog)
        let found = await Task.detached(priority: .userInitiated) {
            CatalogSearch.results(for: query, in: catalog, limit: 25)
        }.value
        if !Task.isCancelled { results = found }
    }
}
