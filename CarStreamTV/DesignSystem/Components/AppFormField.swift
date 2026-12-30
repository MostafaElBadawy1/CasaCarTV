import SwiftUI

/// A labeled field inside a form. Tapping anywhere on its row opens the keyboard.
struct AppFormField: View {
    let title: LocalizedStringKey
    @Binding var text: String
    var isAddress = false
    var isSecret = false
    @FocusState private var isFocused: Bool

    /// Lines the text up with the form's dividers and its other rows.
    private let sideInset = AppDimensions.spaceL + AppDimensions.spaceXS

    var body: some View {
        Group {
            if isSecret {
                SecureField(title, text: $text)
            } else {
                TextField(title, text: $text)
                    .keyboardType(isAddress ? .URL : .default)
            }
        }
        .focused($isFocused)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        // The system field only takes taps on its line of text, so the row takes the rest.
        .frame(maxWidth: .infinity, minHeight: AppDimensions.minTouchTarget + AppDimensions.spaceS)
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
        .listRowInsets(EdgeInsets(top: 0, leading: sideInset, bottom: 0, trailing: sideInset))
    }
}
