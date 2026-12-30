import SwiftUI

/// A name on one side and its value on the other.
struct AppValueRow: View {
    let title: LocalizedStringKey
    let value: String

    var body: some View {
        LabeledContent {
            Text(verbatim: value).foregroundStyle(AppColors.textSecondary)
        } label: {
            Text(title)
        }
    }
}
