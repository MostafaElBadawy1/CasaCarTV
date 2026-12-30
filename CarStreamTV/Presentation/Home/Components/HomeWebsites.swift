import SwiftUI

/// Websites the user can open, ending with a button to add one.
struct HomeWebsites: View {
    @Environment(AppRouter.self) private var router
    let bookmarks: [WebAppBookmark]
    let add: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
            AppSectionHeader(title: "Web", actionTitle: "Add", action: add)
            ScrollView(.horizontal) {
                LazyHStack(spacing: AppDimensions.spaceM) {
                    ForEach(bookmarks) { bookmark in
                        WebsiteTile(bookmark: bookmark) { router.open(bookmark) }
                            .frame(width: AppDimensions.webTileWidth)
                    }
                }
                .padding(.horizontal, AppDimensions.spaceL)
            }
            .scrollIndicators(.hidden)
        }
    }
}
