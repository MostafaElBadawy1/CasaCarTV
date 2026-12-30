import SwiftUI

/// Previous, play and next, plus 15-second jumps for movies and episodes.
struct PlayerControls: View {
    @EnvironmentObject private var player: StreamPlayerManager
    let isLive: Bool

    var body: some View {
        let isPlaying = player.status.isPlaying
        HStack(spacing: AppDimensions.spaceL) {
            AppIconButton(symbol: "backward.end.fill", label: "Previous", font: .title2, action: player.previousItem)
                .disabled(player.queue.count < 2)
            if !isLive {
                AppIconButton(symbol: "gobackward.15", label: "Back 15 seconds", font: .title) { player.seek(by: -15) }
            }
            AppIconButton(
                symbol: isPlaying ? "pause.circle.fill" : "play.circle.fill",
                label: isPlaying ? "Pause" : "Play",
                font: .system(.largeTitle),
                color: AppColors.accent,
                action: player.togglePlayPause
            )
            .scaleEffect(1.6)
            .padding(.horizontal, AppDimensions.spaceM)
            if !isLive {
                AppIconButton(symbol: "goforward.15", label: "Forward 15 seconds", font: .title) { player.seek(by: 15) }
            }
            AppIconButton(symbol: "forward.end.fill", label: "Next", font: .title2, action: player.nextItem)
                .disabled(player.queue.count < 2)
        }
        .padding(.vertical, AppDimensions.spaceM)
    }
}
