import SwiftUI

/// A series with its seasons and episodes.
struct SeriesDetailView: View {
    private enum Phase {
        case loading
        case loaded([SeasonGroup])
        case failed(String)
    }

    @EnvironmentObject private var store: AppStore
    @Environment(AppRouter.self) private var router
    let summary: SeriesSummary

    @State private var phase = Phase.loading
    @State private var seasonID = 0

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppDimensions.spaceM) {
                header
                switch phase {
                case .loading: AppLoading(message: "Loading episodes")
                case .failed(let reason):
                    AppText(verbatim: reason, color: AppColors.textSecondary)
                    AppButton(title: "Try again", symbol: "arrow.clockwise") { Task { await load() } }
                case .loaded(let seasons): episodes(seasons)
                }
            }
            .padding(.horizontal, AppDimensions.spaceL)
            .padding(.vertical, AppDimensions.spaceM)
        }
        .background(AppColors.background)
        .navigationTitle(summary.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: AppDimensions.spaceL) {
            AppArtwork(url: summary.coverURL, placeholder: "tv.fill", fills: true).frame(width: 110, height: 165)
            VStack(alignment: .leading, spacing: AppDimensions.spaceS) {
                AppText(verbatim: summary.name, font: AppFonts.heroTitle)
                if let genre = summary.genre { AppText(verbatim: genre, color: AppColors.textSecondary) }
                if let plot = summary.plot { AppText(verbatim: plot, font: AppFonts.caption).lineLimit(6) }
            }
        }
    }

    @ViewBuilder
    private func episodes(_ seasons: [SeasonGroup]) -> some View {
        if let season = seasons.first(where: { $0.id == seasonID }) ?? seasons.first {
            if seasons.count > 1 {
                AppChipBar(chips: seasons.map { .init(id: $0.id, title: $0.title) }, selection: $seasonID)
                    .padding(.horizontal, -AppDimensions.spaceL)
            }
            ForEach(season.episodes) { episode in
                AppMediaRow(
                    title: episode.title,
                    detail: episode.subtitle ?? season.title,
                    artworkURL: episode.logoURL,
                    placeholder: "play.fill",
                    isPlaying: router.playingItemID == episode.id
                ) { router.play(episode, in: season.episodes) }
            }
        } else {
            AppEmptyState(title: "No episodes", message: "The server didn't list any for this series.")
        }
    }

    private func load() async {
        phase = .loading
        do {
            let seasons = try await store.fetchSeriesDetails(for: summary).seasons
            seasonID = seasons.first?.id ?? 0
            phase = .loaded(seasons)
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}
