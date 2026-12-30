import SwiftUI

/// Two rows of channel logos. A channel without a logo shows its name.
struct ChannelGrid: View {
    let entry: WatchEntry
    let columns: Int

    var body: some View {
        let channels = Array(entry.snapshot.channels.prefix(columns * 2))
        VStack(spacing: AppDimensions.spaceS) {
            row(channels.prefix(columns))
            if channels.count > columns { row(channels.dropFirst(columns)) }
        }
        .padding(AppDimensions.spaceM)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func row(_ channels: ArraySlice<WidgetMedia>) -> some View {
        HStack(spacing: AppDimensions.spaceS) {
            ForEach(channels) { channel in
                WidgetLink(media: channel) { tile(channel) }
            }
            ForEach(channels.count..<max(columns, channels.count), id: \.self) { _ in Color.clear }
        }
    }

    private func tile(_ channel: WidgetMedia) -> some View {
        Color.white.opacity(0.1)
            .overlay {
                if let image = entry.image(for: channel) {
                    WidgetArtwork(image: image).scaledToFit().padding(6)
                } else {
                    AppText(verbatim: channel.title, font: AppFonts.caption, color: AppColors.onVideo)
                        .lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.center).padding(4)
                }
            }
            .clipShape(.rect(cornerRadius: AppDimensions.radiusM))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(channel.title)
    }
}
