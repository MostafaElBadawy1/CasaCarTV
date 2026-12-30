import SwiftUI

/// Starred movies and episodes.
struct HomeSavedTitles: View {
    @Environment(AppRouter.self) private var router
    let items: [MediaItem]
    let seeAll: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
            AppSectionHeader(title: "Saved to watch", actionTitle: "See all", action: seeAll)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: AppDimensions.spaceM) {
                    ForEach(items.prefix(HomeContent.channelLimit)) { item in
                        AppPosterCard(title: item.title, detail: item.categoryName, artworkURL: item.logoURL, placeholder: "film.fill") {
                            router.play(item, in: items)
                        }
                        .frame(width: AppDimensions.posterMinWidth)
                        .contextMenu { FavoriteMenuButton(item: item) }
                    }
                }
                .padding(.horizontal, AppDimensions.spaceL)
            }
            .scrollIndicators(.hidden)
        }
    }
}
