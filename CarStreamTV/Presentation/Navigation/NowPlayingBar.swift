import SwiftUI

/// The strip above the tab bar that shows and controls whatever is playing.
struct NowPlayingBar: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var player: StreamPlayerManager
    @EnvironmentObject private var webApps: WebAppsManager
    @Environment(AppRouter.self) private var router

    var body: some View {
        if let item = player.currentItem {
            bar(
                title: item.title,
                detail: store.isCarPlayConnected ? "On the car screen" : player.currentEPG?.title ?? player.status.displayText,
                artworkURL: item.logoURL,
                placeholder: item.isLive ? "tv.fill" : "film.fill",
                isPlaying: player.status.isPlaying,
                open: { router.isPlayerPresented = true },
                toggle: player.togglePlayPause,
                close: player.stop
            )
        } else if webApps.isProjectedToCarPlay, router.tab != .web {
            bar(
                title: webApps.currentTitle.nilIfBlank ?? "Web page",
                detail: "On the car screen",
                artworkURL: nil,
                placeholder: "globe",
                isPlaying: !webApps.isWebVideoPaused,
                open: { router.tab = .web },
                toggle: webApps.togglePlayPause,
                close: webApps.closeWebSession
            )
        }
    }

    // swiftlint:disable:next function_parameter_count
    private func bar(
        title: String, detail: String, artworkURL: URL?, placeholder: String, isPlaying: Bool,
        open: @escaping () -> Void, toggle: @escaping () -> Void, close: @escaping () -> Void
    ) -> some View {
        AppMediaRow(title: title, detail: detail, artworkURL: artworkURL, placeholder: placeholder, action: open) {
            AppIconButton(symbol: isPlaying ? "pause.fill" : "play.fill", label: isPlaying ? "Pause" : "Play", action: toggle)
            AppIconButton(symbol: "xmark", label: "Stop", font: .body, color: AppColors.textSecondary, action: close)
        }
        .padding(.leading, AppDimensions.spaceS)
        .background(AppColors.surface, in: .rect(cornerRadius: AppDimensions.radiusL))
        .overlay { RoundedRectangle(cornerRadius: AppDimensions.radiusL).strokeBorder(AppColors.separator) }
        .padding(.horizontal, AppDimensions.spaceM)
        .padding(.bottom, AppDimensions.spaceS)
    }
}

extension View {
    /// Keeps the playing strip above the tab bar and content clear of it.
    func nowPlayingBar() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { NowPlayingBar() }
    }
}
