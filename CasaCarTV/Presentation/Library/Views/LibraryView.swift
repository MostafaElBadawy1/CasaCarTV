import SwiftUI

/// Movies and series, with one search field for whichever is showing.
struct LibraryView: View {
    @EnvironmentObject private var store: AppStore
    @State private var section = LibrarySection.movies
    @State private var query = ""
    @State private var movieCategoryID: String?
    @State private var seriesCategoryID: String?
    @State private var selectedMovie: MediaItem?
    @State private var path: [SeriesSummary] = []

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                switch section {
                case .movies: movies
                case .series: series
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) { sectionPicker }
            .background(AppColors.background)
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: section == .movies ? "Search movies" : "Search series")
            .autocorrectionDisabled()
            .toolbar { SyncToolbarItem() }
            .navigationDestination(for: SeriesSummary.self) { SeriesDetailView(summary: $0) }
        }
        .onChange(of: store.activeProfileID) { (movieCategoryID, seriesCategoryID) = (nil, nil) }
    }

    private var sectionPicker: some View {
        Picker("Library", selection: $section) {
            ForEach(LibrarySection.allCases) { AppText($0.title).tag($0) }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, AppDimensions.spaceL)
        .padding(.vertical, AppDimensions.spaceS)
        .background(AppColors.background)
    }

    private var movies: some View {
        CatalogResults(
            entries: store.catalog.movies, version: store.catalog.syncedAt, categoryID: movieCategoryID, query: query
        ) { movies in
            PosterGrid(
                entries: movies, categories: store.catalog.vodCategories, categoryID: $movieCategoryID, query: query,
                emptyMessage: "Movies from your playlist appear here."
            ) { movie in
                AppPosterCard(
                    title: movie.title, detail: movie.year ?? movie.categoryName, artworkURL: movie.logoURL, placeholder: "film.fill"
                ) { selectedMovie = movie }
                .contextMenu { FavoriteMenuButton(item: movie) }
            }
            .sheet(item: $selectedMovie) { MovieDetailView(movie: $0, queue: movies) }
        }
    }

    private var series: some View {
        CatalogResults(
            entries: store.catalog.series, version: store.catalog.syncedAt, categoryID: seriesCategoryID, query: query
        ) { shows in
            PosterGrid(
                entries: shows, categories: store.catalog.seriesCategories, categoryID: $seriesCategoryID, query: query,
                emptyMessage: "Series from your playlist appear here."
            ) { show in
                AppPosterCard(title: show.name, detail: show.genre ?? show.categoryName, artworkURL: show.coverURL, placeholder: "tv.fill") {
                    path.append(show)
                }
            }
        }
    }
}
