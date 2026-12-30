import AVFoundation
import SwiftUI

/// Picture, sound, tracks and AirPlay.
struct PlayerOptions: View {
    @EnvironmentObject private var player: StreamPlayerManager
    let isLive: Bool

    var body: some View {
        let isFilled = player.videoGravity == .resizeAspectFill
        HStack(spacing: AppDimensions.spaceS) {
            AppIconButton(
                symbol: isFilled ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
                label: isFilled ? "Fit whole picture" : "Fill screen",
                action: player.toggleAspectMode
            )
            AppIconButton(
                symbol: player.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                label: player.isMuted ? "Unmute" : "Mute",
                action: player.toggleMute
            )
            if !player.audioTracks.isEmpty || !player.subtitleTracks.isEmpty {
                AppMenu(symbol: "captions.bubble", label: "Audio and subtitles") {
                    tracks("Audio", player.audioTracks, select: player.selectAudioTrack)
                    tracks("Subtitles", player.subtitleTracks, select: player.selectSubtitleTrack)
                }
            }
            if isLive {
                AppIconButton(symbol: "arrow.clockwise", label: "Catch up to live", action: player.refreshLiveStream)
            }
            AirPlayButton().frame(width: AppDimensions.minTouchTarget, height: AppDimensions.minTouchTarget)
        }
    }

    @ViewBuilder
    private func tracks(_ title: LocalizedStringKey, _ tracks: [MediaTrackOption], select: @escaping (String) -> Void) -> some View {
        if !tracks.isEmpty {
            Section(title) {
                ForEach(tracks) { track in
                    AppMenuButton(title: "\(track.displayName)", symbol: track.isSelected ? "checkmark" : nil) { select(track.id) }
                }
            }
        }
    }
}
