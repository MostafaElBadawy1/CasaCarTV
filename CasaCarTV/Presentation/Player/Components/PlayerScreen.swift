import SwiftUI

/// The video, or a note that it is on the car screen, with loading and error states on top.
struct PlayerScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var player: StreamPlayerManager
    @State private var showsPhoneVideo = false

    private var isOnCarOnly: Bool { store.isCarPlayConnected && settings.carPlayPriorityMode && !showsPhoneVideo }

    var body: some View {
        AppColors.videoBackdrop
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
                if isOnCarOnly {
                    VStack(spacing: AppDimensions.spaceM) {
                        AppText("Playing on the car screen", font: AppFonts.rowTitle, color: AppColors.onVideo)
                        AppButton(title: "Show here too") { showsPhoneVideo = true }
                    }
                } else {
                    PlayerLayerView(player: player.player, videoGravity: player.videoGravity)
                }
            }
            .overlay { status }
            .clipped()
    }

    @ViewBuilder private var status: some View {
        switch player.status {
        case .loading, .buffering:
            ProgressView().controlSize(.large).tint(AppColors.onVideo)
        case .failed(let message):
            VStack(spacing: AppDimensions.spaceM) {
                AppText(verbatim: message, color: AppColors.onVideo).multilineTextAlignment(.center)
                AppButton(title: "Try again", symbol: "arrow.clockwise") {
                    if let item = player.currentItem { player.play(item: item, inQueue: player.queue) }
                }
            }
            .padding(AppDimensions.spaceL)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColors.videoBackdrop.opacity(0.8))
        case .idle, .playing, .paused:
            EmptyView()
        }
    }
}
