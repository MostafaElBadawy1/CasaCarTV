import SwiftUI

/// Drag to move through a movie or episode.
struct PlayerScrubber: View {
    @EnvironmentObject private var player: StreamPlayerManager
    /// Set only while dragging, so playback doesn't pull the handle away.
    @State private var dragPosition: Double?

    var body: some View {
        let position = dragPosition ?? player.currentTimeSeconds
        VStack(spacing: AppDimensions.spaceXS) {
            Slider(
                value: Binding(get: { position }, set: { dragPosition = $0 }),
                in: 0...max(player.durationSeconds, 1)
            ) { isDragging in
                guard !isDragging, let target = dragPosition else { return }
                player.seek(to: target)
                dragPosition = nil
            }
            .tint(AppColors.accentFill)
            .accessibilityLabel("Position")
            .accessibilityValue(PlaybackClock.text(position))
            HStack {
                AppText(verbatim: PlaybackClock.text(position), font: AppFonts.timecode, color: AppColors.textSecondary)
                Spacer()
                AppText(verbatim: PlaybackClock.text(player.durationSeconds), font: AppFonts.timecode, color: AppColors.textSecondary)
            }
        }
        .padding(.horizontal, AppDimensions.spaceL)
    }
}
