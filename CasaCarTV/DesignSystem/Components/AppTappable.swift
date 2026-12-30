import SwiftUI

/// Makes a whole card or row tappable.
struct AppTappable<Content: View>: View {
    let action: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Button(action: action) { content }
            .buttonStyle(PressableStyle())
    }
}
