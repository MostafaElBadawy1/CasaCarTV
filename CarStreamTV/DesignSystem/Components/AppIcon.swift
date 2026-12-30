import SwiftUI

/// A decorative symbol. Interactive symbols use `AppIconButton`, which carries a spoken label.
struct AppIcon: View {
    let name: String
    var font: Font = .body
    var color: Color = AppColors.textPrimary

    var body: some View {
        Image(systemName: name)
            .font(font)
            .foregroundStyle(color)
            .accessibilityHidden(true)
    }
}
