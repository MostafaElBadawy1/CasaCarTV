import SwiftUI

/// The app name and whether a car is connected.
struct HomeHeader: View {
    let isCarConnected: Bool

    var body: some View {
        HStack {
            AppText(verbatim: "CasaCarTV", font: AppFonts.wordmark).accessibilityAddTraits(.isHeader)
            Spacer()
            HStack(spacing: 6) {
                AppIcon(name: isCarConnected ? "car.fill" : "car", font: .subheadline, color: tint)
                AppText(isCarConnected ? "CarPlay on" : "No car", font: AppFonts.tileTitle, color: tint)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, AppDimensions.spaceL)
        .padding(.top, AppDimensions.spaceS)
    }

    private var tint: Color { isCarConnected ? AppColors.accent : AppColors.textSecondary }
}
