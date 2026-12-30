import SwiftUI

/// Dims custom content, such as a card or a row, while it is pressed.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}
