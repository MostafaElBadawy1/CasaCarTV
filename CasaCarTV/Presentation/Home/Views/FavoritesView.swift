import SwiftUI

/// Everything the user has starred. Swipe to remove.
struct FavoritesView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(AppRouter.self) private var router

    var body: some View {
        List {
            ForEach(store.favorites) { item in
                AppMediaRow(
                    title: item.title,
                    detail: store.currentProgram(for: item)?.title ?? item.categoryName,
                    artworkURL: item.logoURL,
                    placeholder: item.isLive ? "tv.fill" : "film.fill",
                    isPlaying: router.playingItemID == item.id
                ) { router.play(item, in: store.favorites) }
                .listRowBackground(AppColors.background)
            }
            .onDelete { offsets in
                offsets.map { store.favorites[$0] }.forEach(store.toggleFavorite)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppColors.background)
        .overlay {
            if store.favorites.isEmpty {
                AppEmptyState(title: "Nothing starred", message: "Star a channel or movie to keep it on Home and in the car.")
            }
        }
        .navigationTitle("Favorites")
        .navigationBarTitleDisplayMode(.inline)
    }
}
