import SwiftUI

/// How far along a movie or a live program is.
struct AppProgressBar: View {
    let value: Double

    var body: some View {
        ProgressView(value: min(max(value, 0), 1))
            .tint(AppColors.accentFill)
            .accessibilityLabel("Progress")
    }
}
