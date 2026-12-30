import SwiftUI

/// The four accent colors as swatches.
struct AccentPicker: View {
    @Binding var selection: AccentChoice

    var body: some View {
        VStack(alignment: .leading, spacing: AppDimensions.spaceS) {
            AppText("Accent color", font: .body)
            HStack(spacing: AppDimensions.spaceS) {
                ForEach(AccentChoice.allCases) { choice in
                    AppSwatch(color: Color(uiColor: choice.fill), onColor: Color(uiColor: choice.onFill), name: choice.displayName, isSelected: choice == selection) {
                        selection = choice
                    }
                }
            }
        }
        .padding(.vertical, AppDimensions.spaceXS)
        .sensoryFeedback(.selection, trigger: selection)
    }
}
