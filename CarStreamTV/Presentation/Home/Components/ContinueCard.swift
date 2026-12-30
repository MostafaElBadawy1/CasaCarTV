import SwiftUI

/// The last thing watched, ready to resume with one tap.
struct ContinueCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(AppRouter.self) private var router
    let entry: WatchHistoryEntry

    private var item: MediaItem { entry.item }
    private var program: EPGProgram? { item.isLive ? store.currentProgram(for: item) : nil }
    private var isOn: Bool { router.playingItemID == item.id }

    var body: some View {
        AppCard {
            HStack(alignment: .top, spacing: AppDimensions.spaceL) {
                AppArtwork(url: item.logoURL, placeholder: item.isLive ? "tv.fill" : "film.fill", fills: !item.isLive)
                    .frame(width: 88, height: item.isLive ? 88 : 124)
                VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
                    if item.isLive { AppBadge(text: "LIVE", kind: .live) }
                    AppText(verbatim: item.title, font: AppFonts.heroTitle).lineLimit(2)
                    AppText(verbatim: program?.title ?? item.subtitle ?? item.categoryName, color: AppColors.textSecondary).lineLimit(2)
                }
            }
            if let progress {
                AppProgressBar(value: progress)
            }
            AppButton(title: buttonTitle, symbol: isOn ? "waveform" : "play.fill", kind: .primary, isWide: true) {
                router.play(item, in: item.isLive ? store.catalog.liveChannels : store.watchHistory.map(\.item))
            }
        }
        .padding(.horizontal, AppDimensions.spaceL)
        .task(id: item.id) { _ = await store.loadEPGIfNeeded(for: item) }
    }

    private var progress: Double? {
        if item.isLive { return program?.progress }
        return entry.progress > 0.02 ? entry.progress : nil
    }

    private var buttonTitle: LocalizedStringKey {
        if isOn { return "Playing now" }
        if item.isLive { return "Watch live" }
        guard let position = store.savedResumePosition(for: item) else { return "Play again" }
        return "Resume at \(PlaybackClock.text(position))"
    }
}
