import SwiftUI

struct SeriesView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager

    let onOpenPlayer: () -> Void

    @State private var selectedCategoryID: String?
    @State private var searchText = ""
    @State private var displayLimit = 90

    private let columns = [
        GridItem(.adaptive(minimum: 145, maximum: 190), spacing: 14)
    ]

    private var filteredSeries: [SeriesSummary] {
        var list = store.catalog.series
        if let selectedCategoryID {
            list = list.filter { $0.categoryID == selectedCategoryID }
        }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            list = list.filter { $0.name.lowercased().contains(q) || $0.categoryName.lowercased().contains(q) }
        }
        return list
    }

    private var visibleSeries: ArraySlice<SeriesSummary> {
        filteredSeries.prefix(displayLimit)
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.catalog.series.isEmpty {
                    ContentUnavailableView(
                        "No TV Series",
                        systemImage: "play.rectangle.on.rectangle",
                        description: Text("Add an Xtream Codes account with TV Series to browse seasons and episodes.")
                    )
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            CarPlayStatusPill()

                            if !store.catalog.seriesCategories.isEmpty {
                                CategoryChipBar(
                                    categories: store.catalog.seriesCategories,
                                    selectedCategoryID: $selectedCategoryID
                                )
                            }

                            LazyVGrid(columns: columns, spacing: 16) {
                                ForEach(visibleSeries) { show in
                                    NavigationLink(value: show) {
                                        seriesCard(show)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)

                            if filteredSeries.count > displayLimit {
                                Button {
                                    displayLimit += 120
                                } label: {
                                    Text("Load More Series (\(filteredSeries.count - displayLimit) remaining)")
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
            .navigationTitle("Series")
            .searchable(text: $searchText, prompt: "Search TV series")
            .onChange(of: selectedCategoryID) { _, _ in displayLimit = 90 }
            .onChange(of: searchText) { _, _ in displayLimit = 90 }
            .navigationDestination(for: SeriesSummary.self) { show in
                SeriesDetailView(summary: show, onOpenPlayer: onOpenPlayer)
            }
        }
    }

    private func seriesCard(_ show: SeriesSummary) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                AsyncArtworkImage(url: show.coverURL, placeholderSymbol: "play.rectangle.on.rectangle", cornerRadius: 12)
                    .aspectRatio(2 / 3, contentMode: .fit)

                if let rating = show.rating, !rating.isEmpty {
                    Text("★ \(rating)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(.yellow))
                        .padding(8)
                }
            }

            Text(show.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)

            Text(show.categoryName)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

struct SeriesDetailView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager

    let summary: SeriesSummary
    let onOpenPlayer: () -> Void

    @State private var details: SeriesDetails?
    @State private var selectedSeasonNumber: Int?
    @State private var isLoading = true
    @State private var errorMessage: String?

    private var currentSeason: SeasonGroup? {
        guard let details else { return nil }
        if let selectedSeasonNumber, let match = details.seasons.first(where: { $0.seasonNumber == selectedSeasonNumber }) {
            return match
        }
        return details.seasons.first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 14) {
                    AsyncArtworkImage(url: summary.coverURL, placeholderSymbol: "tv", cornerRadius: 12)
                        .frame(width: 110, height: 165)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(summary.name)
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                        if let rating = summary.rating {
                            Label(rating, systemImage: "star.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.yellow)
                        }
                        if let genre = summary.genre {
                            Text(genre)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let plot = summary.plot {
                            Text(plot)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.8))
                                .lineLimit(5)
                        }
                    }
                }
                .padding(.horizontal, 16)

                if isLoading {
                    HStack {
                        Spacer()
                        ProgressView("Loading seasons & episodes...")
                            .tint(.cyan)
                        Spacer()
                    }
                    .padding(.top, 24)
                } else if let errorMessage {
                    ContentUnavailableView("Could Not Load Series", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                } else if let details, !details.seasons.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(details.seasons) { season in
                                let isSelected = season.seasonNumber == currentSeason?.seasonNumber
                                Button {
                                    selectedSeasonNumber = season.seasonNumber
                                } label: {
                                    Text(season.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(isSelected ? .black : .white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(Capsule().fill(isSelected ? Color.cyan : Color.white.opacity(0.12)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    if let season = currentSeason {
                        LazyVStack(spacing: 10) {
                            ForEach(season.episodes) { episode in
                                episodeRow(episode, inSeason: season.episodes)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 90)
                    }
                } else {
                    ContentUnavailableView("No Episodes", systemImage: "tv.slash", description: Text("This series returned no episodes from the server."))
                }
            }
            .padding(.top, 12)
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(summary.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do {
                let loaded = try await store.fetchSeriesDetails(for: summary)
                details = loaded
                selectedSeasonNumber = loaded.seasons.first?.seasonNumber
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func episodeRow(_ episode: MediaItem, inSeason episodes: [MediaItem]) -> some View {
        HStack(spacing: 12) {
            AsyncArtworkImage(url: episode.logoURL, placeholderSymbol: "play.fill", cornerRadius: 8)
                .frame(width: 72, height: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text(episode.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                if let sub = episode.subtitle {
                    Text(sub)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Image(systemName: "play.circle.fill")
                .font(.title2)
                .foregroundStyle(.cyan)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
        .contentShape(Rectangle())
        .onTapGesture {
            playerManager.play(item: episode, inQueue: episodes)
            onOpenPlayer()
        }
    }
}
