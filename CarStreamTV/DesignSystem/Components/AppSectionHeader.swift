import SwiftUI

/// A section title with an optional button on the trailing side.
struct AppSectionHeader: View {
    let title: LocalizedStringKey
    var actionTitle: LocalizedStringKey?
    var action: () -> Void = {}

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            AppText(title, font: AppFonts.sectionTitle).accessibilityAddTraits(.isHeader)
            Spacer()
            if let actionTitle {
                AppTappable(action: action) {
                    AppText(actionTitle, color: AppColors.accent)
                        .frame(minHeight: AppDimensions.minTouchTarget)
                }
            }
        }
        .frame(minHeight: AppDimensions.minTouchTarget)
        .padding(.horizontal, AppDimensions.spaceL)
    }
}
