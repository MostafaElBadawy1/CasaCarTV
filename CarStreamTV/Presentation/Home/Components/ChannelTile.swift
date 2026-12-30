import SwiftUI

/// One channel: logo, name, and the current program with its progress.
struct ChannelTile: View {
    let channel: MediaItem
    let program: EPGProgram?
    let isPlaying: Bool
    let action: () -> Void

    var body: some View {
        AppTappable(action: action) {
            VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
                AppArtwork(url: channel.logoURL, placeholder: "tv.fill")
                    .frame(height: 76)
                    .overlay {
                        if isPlaying {
                            RoundedRectangle(cornerRadius: AppDimensions.radiusM).strokeBorder(AppColors.accentFill, lineWidth: 2)
                        }
                    }
                AppText(verbatim: channel.title, font: AppFonts.tileTitle).lineLimit(1)
                HStack(spacing: 6) {
                    if let genre = ChannelGenre(categoryName: channel.categoryName) { AppColorMark(color: genre.color) }
                    AppText(verbatim: program?.title ?? channel.categoryName, font: AppFonts.caption, color: AppColors.textSecondary).lineLimit(1)
                }
                if let program { AppProgressBar(value: program.progress) }
            }
            .frame(width: AppDimensions.channelTileWidth)
        }
        .accessibilityElement(children: .combine)
    }
}
