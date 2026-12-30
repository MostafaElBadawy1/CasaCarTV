import SwiftUI

/// A symbol that opens a menu.
struct AppMenu<Content: View>: View {
    let symbol: String
    let label: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        Menu { content } label: {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(AppColors.textPrimary)
                .frame(width: AppDimensions.minTouchTarget, height: AppDimensions.minTouchTarget)
        }
        .accessibilityLabel(label)
    }
}
