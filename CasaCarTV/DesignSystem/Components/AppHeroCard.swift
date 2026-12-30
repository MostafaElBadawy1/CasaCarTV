import SwiftUI

/// A large picture with text over its lower edge, colored from the picture itself.
/// Posters fill the card. Channel logos sit whole on the color, because cropping would cut them.
struct AppHeroCard<Content: View>: View {
    let artworkURL: URL?
    let placeholder: String
    let fills: Bool
    @ViewBuilder let content: Content

    @Environment(\.imageCache) private var imageCache
    @State private var image: UIImage?
    @State private var deep = AppColors.heroBackdrop

    /// Without a picture there is nothing to make room for.
    private var minHeight: CGFloat? {
        guard artworkURL != nil else { return nil }
        return fills ? AppDimensions.heroPoster : AppDimensions.heroLogo
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppDimensions.spaceS) { content }
            .padding(AppDimensions.spaceL)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .bottomLeading)
            .background {
                LinearGradient(
                    stops: [.init(color: deep.opacity(0), location: 0.36), .init(color: deep.opacity(0.9), location: 0.62), .init(color: deep, location: 0.8)],
                    startPoint: .top, endPoint: .bottom
                )
            }
            .background(alignment: .top) { artwork }
            .background(deep)
            .clipShape(.rect(cornerRadius: AppDimensions.radiusL))
            .task(id: artworkURL) {
                let loaded: UIImage? = if let artworkURL {
                    await imageCache.image(for: artworkURL, targetSize: CGSize(width: 400, height: 400), scale: 3)
                } else { nil }
                guard !Task.isCancelled else { return }
                image = loaded
                deep = loaded.flatMap(ArtworkTint.init(image:)).map { Color(uiColor: $0.deep) } ?? AppColors.heroBackdrop
            }
    }

    @ViewBuilder private var artwork: some View {
        if let image {
            if fills {
                Color.clear.overlay(alignment: .top) { Image(uiImage: image).resizable().scaledToFill() }.clipped().accessibilityHidden(true)
            } else {
                Image(uiImage: image).resizable().scaledToFit()
                    .frame(height: AppDimensions.heroLogoArt)
                    .frame(maxWidth: .infinity)
                    .padding(AppDimensions.spaceL)
                    .accessibilityHidden(true)
            }
        } else if artworkURL != nil {
            AppIcon(name: placeholder, font: .largeTitle, color: AppColors.onVideoSecondary)
                .frame(maxWidth: .infinity)
                .padding(.top, AppDimensions.heroLogoArt / 2)
        }
    }
}
