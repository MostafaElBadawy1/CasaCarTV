import SwiftUI

/// Controls the page on the car screen: type, play, scroll and zoom.
struct CarScreenRemote: View {
    @EnvironmentObject private var webApps: WebAppsManager

    var body: some View {
        ScrollView {
            VStack(spacing: AppDimensions.spaceXL) {
                AppText(verbatim: webApps.currentTitle.nilIfBlank ?? webApps.currentURLString, font: AppFonts.heroTitle)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                CarScreenTypingField()
                HStack(spacing: AppDimensions.spaceXL) {
                    AppIconButton(symbol: "gobackward.15", label: "Back 15 seconds", font: .title) { webApps.seek(by: -15) }
                    AppIconButton(
                        symbol: webApps.isWebVideoPaused ? "play.circle.fill" : "pause.circle.fill",
                        label: webApps.isWebVideoPaused ? "Play" : "Pause",
                        font: .system(.largeTitle).weight(.regular),
                        color: AppColors.accent,
                        action: webApps.togglePlayPause
                    )
                    .scaleEffect(1.5)
                    AppIconButton(symbol: "goforward.15", label: "Forward 15 seconds", font: .title) { webApps.seek(by: 15) }
                }
                VStack(spacing: AppDimensions.spaceM) {
                    HStack(spacing: AppDimensions.spaceM) {
                        AppButton(title: "Scroll up", symbol: "chevron.up", isWide: true) { webApps.scrollPage(deltaY: -360) }
                        AppButton(title: "Scroll down", symbol: "chevron.down", isWide: true) { webApps.scrollPage(deltaY: 360) }
                    }
                    AppButton(
                        title: webApps.isVideoZoomed ? "Show whole page" : "Fill screen with video",
                        symbol: webApps.isVideoZoomed ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
                        isWide: true,
                        action: webApps.toggleFullscreenVideoFocus
                    )
                    AppButton(title: "Move back to iPhone", symbol: "iphone", isWide: true) { webApps.bringBackToPhone() }
                }
            }
            .padding(AppDimensions.spaceL)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}
