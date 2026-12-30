import SwiftUI

/// A small upright bar of color that helps the eye find a group in a long list.
struct AppColorMark: View {
    let color: Color

    var body: some View {
        Capsule().fill(color).frame(width: 3, height: 12).accessibilityHidden(true)
    }
}
