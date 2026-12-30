import SwiftUI

/// Starred channels with what's on now.
struct HomeChannels: View {
    @EnvironmentObject private var store: AppStore
    @Environment(AppRouter.self) private var router
    let channels: [MediaItem]
    let areFavorites: Bool
    let seeAll: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
            AppSectionHeader(title: areFavorites ? "Your channels" : "Channels", actionTitle: "See all", action: seeAll)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: AppDimensions.spaceM) {
                    ForEach(channels) { channel in
                        ChannelTile(
                            channel: channel,
                            program: store.currentProgram(for: channel),
                            isPlaying: router.playingItemID == channel.id
                        ) { router.play(channel, in: channels) }
                        .contextMenu {
                            FavoriteMenuButton(item: channel)
                        }
                        .task(id: channel.id) { _ = await store.loadEPGIfNeeded(for: channel) }
                    }
                }
                .padding(.horizontal, AppDimensions.spaceL)
            }
            .scrollIndicators(.hidden)
            if !areFavorites {
                AppText("Star channels in Live to keep them here.", font: AppFonts.caption, color: AppColors.textSecondary)
                    .padding(.horizontal, AppDimensions.spaceL)
                    .padding(.top, AppDimensions.spaceXS)
            }
        }
    }
}
