import SwiftUI

/// A color the user can pick, with its name below.
struct AppSwatch: View {
    let color: Color
    let onColor: Color
    let name: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        AppTappable(action: action) {
            VStack(spacing: AppDimensions.spaceXS) {
                RoundedRectangle(cornerRadius: AppDimensions.radiusM)
                    .fill(color)
                    .frame(height: AppDimensions.minTouchTarget)
                    .overlay {
                        if isSelected { AppIcon(name: "checkmark", font: AppFonts.rowTitle, color: onColor) }
                    }
                AppText(verbatim: name, font: AppFonts.caption, color: isSelected ? AppColors.textPrimary : AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
