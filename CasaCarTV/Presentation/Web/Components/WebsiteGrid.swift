import SwiftUI

/// The saved websites.
struct WebsiteGrid: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var webApps: WebAppsManager

    private let columns = [GridItem(.adaptive(minimum: AppDimensions.webTileWidth), spacing: AppDimensions.spaceM)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppDimensions.spaceL) {
                LazyVGrid(columns: columns, spacing: AppDimensions.spaceM) {
                    ForEach(webApps.allBookmarks) { bookmark in
                        WebsiteTile(bookmark: bookmark) { webApps.open(bookmark: bookmark) }
                            .contextMenu { menu(for: bookmark) }
                    }
                }
                AppText(
                    "Pick a video here, then send it to the car. Sign-ins are remembered. Netflix and similar services block video inside other apps.",
                    font: AppFonts.caption,
                    color: AppColors.textSecondary
                )
            }
            .padding(AppDimensions.spaceL)
        }
    }

    @ViewBuilder
    private func menu(for bookmark: WebAppBookmark) -> some View {
        if store.isCarPlayConnected {
            AppMenuButton(title: "Open in car", symbol: "car.fill") { webApps.open(bookmark: bookmark, projectImmediately: true) }
        }
        if !bookmark.isBuiltIn {
            AppMenuButton(title: "Remove", symbol: "trash", role: .destructive) { webApps.deleteCustomBookmark(bookmark) }
        }
    }
}
