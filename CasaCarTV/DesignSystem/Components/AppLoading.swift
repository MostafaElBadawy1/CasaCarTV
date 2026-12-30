import SwiftUI

/// A spinner with a short explanation.
struct AppLoading: View {
    var message: LocalizedStringKey = "Loading"

    var body: some View {
        HStack(spacing: AppDimensions.spaceS) {
            ProgressView().tint(AppColors.accent)
            AppText(message, color: AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(AppDimensions.spaceL)
    }
}
