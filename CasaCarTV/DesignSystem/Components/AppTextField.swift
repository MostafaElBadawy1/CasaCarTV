import SwiftUI

/// A single-line field on a filled background, with a clear button.
struct AppTextField: View {
    let placeholder: LocalizedStringKey
    @Binding var text: String
    var symbol = "magnifyingglass"
    var isAddress = false
    var submitLabel: SubmitLabel = .go
    let onSubmit: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: AppDimensions.spaceS) {
            AppIcon(name: symbol, color: AppColors.textSecondary)
            TextField(placeholder, text: $text)
                .font(.body)
                .foregroundStyle(AppColors.textPrimary)
                .keyboardType(isAddress ? .webSearch : .default)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($isFocused)
                .submitLabel(submitLabel)
                .onSubmit(onSubmit)
            if !text.isEmpty {
                AppIconButton(symbol: "xmark.circle.fill", label: "Clear text", font: .body, color: AppColors.textSecondary) { text = "" }
            }
        }
        .padding(.leading, AppDimensions.spaceM)
        .frame(minHeight: AppDimensions.minTouchTarget)
        .background(AppColors.surfaceRaised, in: .rect(cornerRadius: AppDimensions.radiusM))
        // The system field only takes taps on its line of text, about half the height of the box.
        .contentShape(.rect(cornerRadius: AppDimensions.radiusM))
        .onTapGesture { isFocused = true }
    }
}
