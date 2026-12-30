import SwiftUI

/// The star next to a title.
struct FavoriteButton: View {
    @EnvironmentObject private var store: AppStore
    let item: MediaItem

    var body: some View {
        let isFavorite = store.isFavorite(item)
        AppIconButton(
            symbol: isFavorite ? "star.fill" : "star",
            label: isFavorite ? "Remove star" : "Add star",
            font: .body,
            color: isFavorite ? AppColors.accent : AppColors.textSecondary
        ) { store.toggleFavorite(item) }
    }
}
