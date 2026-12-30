import SwiftUI

/// Every live channel, by category.
struct LiveView: View {
    private static let pageSize = 120

    @EnvironmentObject private var store: AppStore
    @Environment(AppRouter.self) private var router
    @State private var categoryID: String?
    @State private var query = ""
    @State private var limit = Self.pageSize
    @State private var isAddingPlaylist = false

    var body: some View {
        NavigationStack {
            CatalogResults(
                entries: store.catalog.liveChannels, version: store.catalog.syncedAt, categoryID: categoryID, query: query
            ) { channels in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        CategoryBar(categories: store.catalog.liveCategories, selection: $categoryID)
                        ForEach(channels.prefix(limit)) { channel in
                            row(channel, in: channels)
                        }
                        .padding(.horizontal, AppDimensions.spaceL)
                        LoadMoreTrigger(isNeeded: channels.count > limit) { limit += Self.pageSize }
                    }
                }
                .refreshable { await store.syncActiveProfile() }
                .overlay { emptyState(channels) }
            }
            .background(AppColors.background)
            .navigationTitle("Live")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search channels")
            .autocorrectionDisabled()
            .onChange(of: categoryID) { limit = Self.pageSize }
            .onChange(of: query) { limit = Self.pageSize }
            .onChange(of: store.activeProfileID) { categoryID = nil }
            .toolbar { SyncToolbarItem() }
        }
        .sheet(isPresented: $isAddingPlaylist) { AddPlaylistView() }
    }

    private func row(_ channel: MediaItem, in channels: [MediaItem]) -> some View {
        AppMediaRow(
            title: channel.title,
            detail: store.currentProgram(for: channel)?.title ?? channel.categoryName,
            artworkURL: channel.logoURL,
            placeholder: "tv.fill",
            mark: ChannelGenre(categoryName: channel.categoryName)?.color,
            isPlaying: router.playingItemID == channel.id,
            action: { router.play(channel, in: channels) },
            trailing: { FavoriteButton(item: channel) }
        )
    }

    @ViewBuilder
    private func emptyState(_ channels: [MediaItem]) -> some View {
        if store.catalog.liveChannels.isEmpty, !store.isSyncing {
            AppEmptyState(
                title: "No channels yet",
                message: "Add a playlist to watch live TV here and in the car.",
                actionTitle: "Add playlist"
            ) { isAddingPlaylist = true }
        } else if channels.isEmpty, query.nilIfBlank != nil {
            AppEmptyState(title: "No matches", message: "Check the spelling or choose another category.")
        }
    }
}
