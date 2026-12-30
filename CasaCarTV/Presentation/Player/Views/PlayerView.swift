import SwiftUI

/// The full player: video, controls and what's on next.
struct PlayerView: View {
    @EnvironmentObject private var player: StreamPlayerManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDimensions.spaceL) {
                    PlayerScreen()
                    if let item = player.currentItem {
                        PlayerTitle(item: item, programTitle: player.currentEPG?.title)
                        if !item.isLive, player.durationSeconds > 1 { PlayerScrubber() }
                        PlayerControls(isLive: item.isLive)
                        PlayerOptions(isLive: item.isLive)
                        if item.isLive { ProgramList(programs: player.upcomingEPG) }
                    }
                }
                .padding(.bottom, AppDimensions.spaceXL)
            }
            .background { AppArtworkWash(url: player.currentItem?.logoURL) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    AppIconButton(symbol: "chevron.down", label: "Close player", font: .body) { dismiss() }
                }
                if let item = player.currentItem {
                    ToolbarItem(placement: .topBarTrailing) { FavoriteButton(item: item) }
                }
            }
        }
        .tint(AppColors.accent)
        .onChange(of: player.currentItem == nil) { _, isStopped in
            if isStopped { dismiss() }
        }
    }
}
