import SwiftUI

/// A symbol-only button with a full-size touch area and a label for VoiceOver.
struct AppIconButton: View {
    let symbol: String
    let label: LocalizedStringKey
    var font: Font = .title3
    var color: Color = AppColors.textPrimary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(font)
                .foregroundStyle(color)
                .frame(minWidth: AppDimensions.minTouchTarget, minHeight: AppDimensions.minTouchTarget)
                .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}
