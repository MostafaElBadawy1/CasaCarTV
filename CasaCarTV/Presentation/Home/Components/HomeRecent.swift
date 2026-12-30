import SwiftUI

/// Recently watched, apart from the one in the Continue card.
struct HomeRecent: View {
    @Environment(AppRouter.self) private var router
    let entries: [WatchHistoryEntry]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AppSectionHeader(title: "Recent")
            ForEach(entries) { entry in
                AppMediaRow(
                    title: entry.item.title,
                    detail: entry.item.categoryName,
                    artworkURL: entry.item.logoURL,
                    placeholder: entry.item.isLive ? "tv.fill" : "film.fill",
                    isPlaying: router.playingItemID == entry.id,
                    progress: entry.item.isLive || entry.progress < 0.02 ? nil : entry.progress
                ) { router.play(entry.item, in: entries.map(\.item)) }
            }
            .padding(.horizontal, AppDimensions.spaceL)
        }
    }
}
