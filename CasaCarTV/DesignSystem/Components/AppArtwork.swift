import SwiftUI

/// A channel logo or poster, with a symbol while it loads or when there isn't one.
struct AppArtwork: View {
    let url: URL?
    let placeholder: String
    var fills = false
    var cornerRadius = AppDimensions.radiusM

    @Environment(\.imageCache) private var imageCache
    @State private var image: UIImage?

    var body: some View {
        AppColors.surfaceRaised
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: fills ? .fill : .fit)
                        .padding(fills ? 0 : AppDimensions.spaceXS)
                } else {
                    AppIcon(name: placeholder, font: .title3, color: AppColors.textSecondary)
                }
            }
            .clipShape(.rect(cornerRadius: cornerRadius))
            .accessibilityHidden(true)
            .task(id: url) {
                image = nil
                guard let url else { return }
                image = await imageCache.image(for: url)
            }
    }
}
