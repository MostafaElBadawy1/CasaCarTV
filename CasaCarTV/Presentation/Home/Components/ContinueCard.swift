import SwiftUI

/// The last thing watched, large and ready to resume with one tap.
struct ContinueCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(AppRouter.self) private var router
    let entry: WatchHistoryEntry

    private var item: MediaItem { entry.item }
    private var artworkURL: URL? { item.isLive ? item.logoURL : item.backdropURL ?? item.logoURL }
    private var program: EPGProgram? { item.isLive ? store.currentProgram(for: item) : nil }

    var body: some View {
        AppHeroCard(artworkURL: artworkURL, placeholder: item.isLive ? "tv.fill" : "film.fill", fills: !item.isLive) {
            if item.isLive { AppBadge(text: "LIVE", kind: .live) }
            AppText(verbatim: item.title, font: AppFonts.heroTitle, color: AppColors.onVideo).lineLimit(2)
            AppText(verbatim: program?.title ?? item.subtitle ?? item.categoryName, color: AppColors.onVideoSecondary).lineLimit(2)
            if let progress {
                AppProgressBar(value: progress)
            }
            AppButton(title: buttonTitle, symbol: "play.fill", kind: .primary, isWide: true) {
                router.play(item, in: item.isLive ? store.catalog.liveChannels : store.watchHistory.map(\.item))
            }
            .padding(.top, AppDimensions.spaceXS)
        }
        // The card is dark in both appearances, so what sits on it uses the dark colors.
        .environment(\.colorScheme, .dark)
        .padding(.horizontal, AppDimensions.spaceL)
        .task(id: item.id) { _ = await store.loadEPGIfNeeded(for: item) }
    }

    private var progress: Double? {
        if item.isLive { return program?.progress }
        return entry.progress > 0.02 ? entry.progress : nil
    }

    private var buttonTitle: LocalizedStringKey {
        if item.isLive { return "Watch live" }
        guard let position = store.savedResumePosition(for: item) else { return "Play again" }
        return "Resume at \(PlaybackClock.text(position))"
    }
}
