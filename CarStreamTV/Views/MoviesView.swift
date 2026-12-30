import SwiftUI

struct MoviesView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager

    let onOpenPlayer: () -> Void

    @State private var selectedCategoryID: String?
    @State private var searchText = ""
    @State private var selectedMovie: MediaItem?
    @State private var displayLimit = 90

    private let columns = [
        GridItem(.adaptive(minimum: 145, maximum: 190), spacing: 14)
    ]

    private var filteredMovies: [MediaItem] {
        var list = store.catalog.movies
        if let selectedCategoryID {
            list = list.filter { $0.categoryID == selectedCategoryID }
        }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            list = list.filter { $0.title.lowercased().contains(q) || $0.categoryName.lowercased().contains(q) }
        }
        return list
    }

    private var visibleMovies: ArraySlice<MediaItem> {
        filteredMovies.prefix(displayLimit)
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.catalog.movies.isEmpty {
                    ContentUnavailableView(
                        "No Movies",
                        systemImage: "film",
                        description: Text("Add an Xtream Codes playlist with VOD content or load the built-in Demo Streams.")
                    )
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            CarPlayStatusPill()

                            if !store.catalog.vodCategories.isEmpty {
                                CategoryChipBar(
                                    categories: store.catalog.vodCategories,
                                    selectedCategoryID: $selectedCategoryID
                                )
                            }

                            LazyVGrid(columns: columns, spacing: 16) {
                                ForEach(visibleMovies) { movie in
                                    movieCard(movie)
                                }
                            }
                            .padding(.horizontal, 16)

                            if filteredMovies.count > displayLimit {
                                Button {
                                    displayLimit += 120
                                } label: {
                                    Text("Load More Movies (\(filteredMovies.count - displayLimit) remaining)")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.1)))
                                }
                                .foregroundStyle(.cyan)
                                .padding(.horizontal, 16)
                            }

                            Spacer().frame(height: 84)
                        }
                        .padding(.top, 4)
                    }
                    .refreshable {
                        await store.syncActiveProfile()
                    }
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Movies")
            .searchable(text: $searchText, prompt: "Search movies")
            .onChange(of: selectedCategoryID) { _, _ in displayLimit = 90 }
            .onChange(of: searchText) { _, _ in displayLimit = 90 }
            .sheet(item: $selectedMovie) { movie in
                MovieDetailSheet(movie: movie, queue: filteredMovies) {
                    selectedMovie = nil
                    onOpenPlayer()
                }
                .environmentObject(store)
                .environmentObject(playerManager)
            }
        }
    }

    private func movieCard(_ movie: MediaItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                AsyncArtworkImage(url: movie.logoURL, placeholderSymbol: "film.fill", cornerRadius: 12)
                    .aspectRatio(2 / 3, contentMode: .fit)

                if let rating = movie.rating, !rating.isEmpty {
                    Text("★ \(rating)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(.yellow))
                        .padding(8)
                }
            }

            Text(movie.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)

            Text(movie.categoryName)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            selectedMovie = movie
        }
    }
}

struct MovieDetailSheet: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager
    @Environment(\.dismiss) private var dismiss

    let movie: MediaItem
    let queue: [MediaItem]
    let onPlayStarted: () -> Void

    @State private var details: VODDetails?
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    AsyncArtworkImage(
                        url: details?.backdropURL ?? movie.logoURL,
                        placeholderSymbol: "film.fill",
                        cornerRadius: 16
                    )
                    .frame(height: 220)
                    .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(movie.title)
                            .font(.title2.bold())
                            .foregroundStyle(.white)

                        HStack(spacing: 10) {
                            if let rating = details?.rating ?? movie.rating {
                                Label(rating, systemImage: "star.fill")
                                    .foregroundStyle(.yellow)
                            }
                            if let duration = details?.duration {
                                Label(duration, systemImage: "clock")
                            }
                            if let ext = movie.containerExtension {
                                Text(ext.uppercased())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color.white.opacity(0.14)))
                            }
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                        HStack(spacing: 12) {
                            Button {
                                playerManager.play(item: movie, inQueue: queue)
                                onPlayStarted()
                            } label: {
                                Label(
                                    store.savedResumePosition(for: movie) != nil ? "Resume Movie" : "Play Movie",
                                    systemImage: "play.fill"
                                )
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.cyan)
                            .foregroundStyle(.black)

                            Button {
                                store.toggleFavorite(movie)
                            } label: {
                                Image(systemName: store.isFavorite(movie) ? "star.fill" : "star")
                                    .frame(width: 44, height: 34)
                            }
                            .buttonStyle(.bordered)
                            .tint(store.isFavorite(movie) ? .yellow : .white)
                        }
                        .padding(.top, 4)

                        if isLoading {
                            ProgressView("Loading movie details...")
                                .tint(.cyan)
                                .padding(.top, 8)
                        } else {
                            if let plot = details?.plot {
                                Text(plot)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.88))
                                    .padding(.top, 6)
                            }
                            if let genre = details?.genre {
                                metaRow("Genre", value: genre)
                            }
                            if let director = details?.director {
                                metaRow("Director", value: director)
                            }
                            if let cast = details?.cast {
                                metaRow("Cast", value: cast)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 12)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Movie Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                details = try? await store.fetchVODDetails(for: movie)
                isLoading = false
            }
        }
    }

    private func metaRow(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.top, 4)
    }
}
