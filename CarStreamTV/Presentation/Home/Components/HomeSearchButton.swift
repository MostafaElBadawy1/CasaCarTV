import SwiftUI

/// Looks like a search field and opens the search screen.
struct HomeSearchButton: View {
    let action: () -> Void

    var body: some View {
        AppTappable(action: action) {
            HStack(spacing: AppDimensions.spaceS) {
                AppIcon(name: "magnifyingglass", color: AppColors.textSecondary)
                AppText("Search channels, movies, series", font: .body, color: AppColors.textSecondary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, AppDimensions.spaceM)
            .frame(minHeight: AppDimensions.minTouchTarget)
            .background(AppColors.surfaceRaised, in: .rect(cornerRadius: AppDimensions.radiusM))
        }
        .padding(.horizontal, AppDimensions.spaceL)
    }
}
