import SwiftUI

/// A soft color from the artwork at the top of a screen, fading into the app's background.
struct AppArtworkWash: View {
    let url: URL?

    @Environment(\.imageCache) private var imageCache
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tint: ArtworkTint?

    var body: some View {
        AppColors.background
            .overlay(alignment: .top) {
                if let tint {
                    LinearGradient(colors: [Color(uiColor: tint.wash), AppColors.background], startPoint: .top, endPoint: .bottom)
                        .frame(height: AppDimensions.washHeight)
                        .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: tint)
            .ignoresSafeArea()
            .accessibilityHidden(true)
            .task(id: url) {
                guard let url, let image = await imageCache.image(for: url) else { return tint = nil }
                tint = ArtworkTint(image: image)
            }
    }
}
