import SwiftUI
import WidgetKit

/// A logo or poster that keeps its own colors, even on a tinted Home Screen.
struct WidgetArtwork: View {
    let image: UIImage

    var body: some View {
        if #available(iOS 18.0, *) {
            Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor)
        } else {
            Image(uiImage: image).resizable()
        }
    }
}
