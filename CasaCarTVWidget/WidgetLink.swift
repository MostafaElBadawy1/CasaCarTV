import SwiftUI

/// Opens the app and plays `media`.
struct WidgetLink<Content: View>: View {
    let media: WidgetMedia
    @ViewBuilder let content: Content

    var body: some View {
        if let url = DeepLink.play(itemID: media.id).url {
            Link(destination: url) { content }
        } else {
            content
        }
    }
}
