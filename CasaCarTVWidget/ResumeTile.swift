import SwiftUI

/// The last thing watched: its picture, name and how far along it is.
struct ResumeTile: View {
    let media: WidgetMedia
    let image: UIImage?

    var body: some View {
        let deep = image.flatMap(ArtworkTint.init(image:)).map { Color(uiColor: $0.deep) } ?? AppColors.heroBackdrop
        VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
            if media.isLive, let image {
                WidgetArtwork(image: image).scaledToFit().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Spacer(minLength: 0)
            }
            AppText(verbatim: media.title, font: AppFonts.tileTitle, color: AppColors.onVideo).lineLimit(2)
            HStack(spacing: 6) {
                AppIcon(name: "play.fill", font: AppFonts.caption, color: AppColors.accentFill)
                if let progress = media.progress {
                    ProgressView(value: progress).tint(AppColors.accentFill)
                } else {
                    AppText(media.isLive ? "Live" : "Play", font: AppFonts.caption, color: AppColors.onVideoSecondary)
                }
            }
        }
        .padding(AppDimensions.spaceL)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .background {
            LinearGradient(colors: [deep.opacity(0), deep.opacity(0.9), deep], startPoint: .init(x: 0.5, y: 0.4), endPoint: .init(x: 0.5, y: 0.9))
        }
        .background {
            if !media.isLive, let image {
                Color.clear.overlay(alignment: .top) { WidgetArtwork(image: image).scaledToFill() }.clipped()
            }
        }
        .background(deep)
        .accessibilityElement(children: .combine)
    }
}
