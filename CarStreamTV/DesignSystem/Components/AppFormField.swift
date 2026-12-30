import SwiftUI

/// A labeled field inside a form.
struct AppFormField: View {
    let title: LocalizedStringKey
    @Binding var text: String
    var isAddress = false
    var isSecret = false

    var body: some View {
        Group {
            if isSecret {
                SecureField(title, text: $text)
            } else {
                TextField(title, text: $text)
                    .keyboardType(isAddress ? .URL : .default)
            }
        }
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
    }
}
