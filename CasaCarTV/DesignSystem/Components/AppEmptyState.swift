import SwiftUI

/// Explains why a screen is empty and what to do next.
struct AppEmptyState: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var actionTitle: LocalizedStringKey?
    var action: () -> Void = {}

    var body: some View {
        VStack(spacing: AppDimensions.spaceM) {
            AppText(title, font: AppFonts.heroTitle)
            AppText(message, color: AppColors.textSecondary)
            if let actionTitle {
                AppButton(title: actionTitle, kind: .primary, action: action).padding(.top, AppDimensions.spaceS)
            }
        }
        .multilineTextAlignment(.center)
        .padding(AppDimensions.spaceXL)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
