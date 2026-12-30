import SwiftUI

/// A movie's description, with buttons to play and star it.
struct MovieDetailView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    let movie: MediaItem
    let queue: [MediaItem]

    @State private var details: VODDetails?
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppDimensions.spaceL) {
                    HStack(alignment: .top, spacing: AppDimensions.spaceL) {
                        AppArtwork(url: movie.logoURL, placeholder: "film.fill", fills: true).frame(width: 120, height: 180)
                        VStack(alignment: .leading, spacing: AppDimensions.spaceS) {
                            AppText(verbatim: movie.title, font: AppFonts.heroTitle)
                            AppText(verbatim: facts, color: AppColors.textSecondary)
                        }
                    }
                    HStack(spacing: AppDimensions.spaceS) {
                        AppButton(title: playTitle, symbol: "play.fill", kind: .primary, isWide: true, action: play)
                        FavoriteButton(item: movie)
                    }
                    if isLoading {
                        AppLoading(message: "Loading details")
                    } else {
                        if let plot = details?.plot { AppText(verbatim: plot) }
                        fact("Director", details?.director)
                        fact("Cast", details?.cast)
                    }
                }
                .padding(AppDimensions.spaceL)
            }
            .background(AppColors.background)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    AppIconButton(symbol: "xmark", label: "Close", font: .body) { dismiss() }
                }
            }
        }
        .task {
            // The movie still plays without its description, so a failure only hides that part.
            details = try? await store.fetchVODDetails(for: movie)
            isLoading = false
        }
    }

    private var facts: String {
        [details?.releaseDate ?? movie.year, details?.duration, details?.genre ?? movie.categoryName, (details?.rating ?? movie.rating).map { "★ \($0)" }]
            .compactMap { $0?.nilIfBlank }
            .joined(separator: "\n")
    }

    private var playTitle: LocalizedStringKey {
        store.savedResumePosition(for: movie).map { "Resume at \(PlaybackClock.text($0))" } ?? "Play"
    }

    private func play() {
        dismiss()
        // Two sheets can't be open at once, so wait for this one to close.
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            router.play(movie, in: queue)
        }
    }

    @ViewBuilder
    private func fact(_ title: LocalizedStringKey, _ value: String?) -> some View {
        if let value = value?.nilIfBlank {
            VStack(alignment: .leading, spacing: 2) {
                AppText(title, font: AppFonts.caption, color: AppColors.textSecondary)
                AppText(verbatim: value)
            }
        }
    }
}
