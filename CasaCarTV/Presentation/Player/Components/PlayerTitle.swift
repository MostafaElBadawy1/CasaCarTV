import SwiftUI

/// What's playing.
struct PlayerTitle: View {
    let item: MediaItem
    let programTitle: String?

    var body: some View {
        HStack(alignment: .top, spacing: AppDimensions.spaceM) {
            VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
                AppText(verbatim: item.title, font: AppFonts.heroTitle).lineLimit(2)
                AppText(verbatim: programTitle ?? item.subtitle ?? item.categoryName, color: AppColors.textSecondary).lineLimit(2)
            }
            Spacer(minLength: 0)
            if item.isLive { AppBadge(text: "LIVE", kind: .live).padding(.top, 6) }
        }
        .padding(.horizontal, AppDimensions.spaceL)
    }
}
