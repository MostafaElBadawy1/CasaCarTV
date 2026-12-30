import SwiftUI

/// The first screen: pick up where you left off, or reach a channel or website in one tap.
struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var webApps: WebAppsManager
    @Environment(AppRouter.self) private var router

    @State private var path: [HomeRoute] = []
    @State private var isAddingPlaylist = false
    @State private var isAddingWebsite = false

    var body: some View {
        let content = HomeContent(favorites: store.favorites, history: store.watchHistory, liveChannels: store.catalog.liveChannels)
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: AppDimensions.spaceXL) {
                    VStack(spacing: AppDimensions.spaceM) {
                        HomeHeader(isCarConnected: store.isCarPlayConnected)
                        HomeSearchButton { path.append(.search) }
                    }
                    if store.profiles.isEmpty {
                        HomeSetupCard(addPlaylist: { isAddingPlaylist = true }, tryDemo: store.loadDemoPlaylist)
                    }
                    if let entry = content.continueEntry, entry.id != router.playingItemID {
                        ContinueCard(entry: entry)
                    }
                    if !content.channels.isEmpty {
                        HomeChannels(channels: content.channels, areFavorites: content.hasFavoriteChannels) {
                            if content.hasFavoriteChannels { path.append(.favorites) } else { router.tab = .live }
                        }
                    }
                    HomeWebsites(bookmarks: webApps.allBookmarks) { isAddingWebsite = true }
                    if !content.savedTitles.isEmpty {
                        HomeSavedTitles(items: content.savedTitles) { path.append(.favorites) }
                    }
                    if !content.recent.isEmpty {
                        HomeRecent(entries: content.recent)
                    }
                }
                .padding(.bottom, AppDimensions.spaceXL)
            }
            .background(AppColors.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .search: SearchView()
                case .favorites: FavoritesView()
                case .series(let show): SeriesDetailView(summary: show)
                }
            }
        }
        .sheet(isPresented: $isAddingPlaylist) { AddPlaylistView() }
        .sheet(isPresented: $isAddingWebsite) { AddWebsiteView() }
    }
}
