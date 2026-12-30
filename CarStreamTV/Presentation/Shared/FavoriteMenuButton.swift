import SwiftUI

/// Adds or removes a star from a long-press menu.
struct FavoriteMenuButton: View {
    @EnvironmentObject private var store: AppStore
    let item: MediaItem

    var body: some View {
        let isFavorite = store.isFavorite(item)
        AppMenuButton(title: isFavorite ? "Remove star" : "Add star", symbol: isFavorite ? "star.slash" : "star") {
            store.toggleFavorite(item)
        }
    }
}
