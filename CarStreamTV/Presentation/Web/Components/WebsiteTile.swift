import SwiftUI

/// A website's symbol and name.
struct WebsiteTile: View {
    let bookmark: WebAppBookmark
    let action: () -> Void

    var body: some View {
        AppTappable(action: action) {
            VStack(alignment: .leading, spacing: AppDimensions.spaceM) {
                AppIcon(name: bookmark.symbolName, font: .title3, color: AppColors.accent)
                    .frame(height: 24)
                AppText(verbatim: bookmark.name, font: AppFonts.tileTitle)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(AppDimensions.spaceM)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColors.surface, in: .rect(cornerRadius: AppDimensions.radiusM))
        }
    }
}
