import SwiftUI
import WidgetKit

/// Small: one thing to watch. Medium: that, plus channels.
struct WatchWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WatchEntry

    private var resume: WidgetMedia? { entry.snapshot.resume }
    private var channels: [WidgetMedia] { entry.snapshot.channels }

    var body: some View {
        content
            .containerBackground(for: .widget) { AppColors.heroBackdrop }
            .environment(\.colorScheme, .dark)
    }

    @ViewBuilder private var content: some View {
        if let main = resume ?? channels.first {
            if family == .systemSmall || channels.isEmpty {
                tile(main).widgetURL(DeepLink.play(itemID: main.id).url)
            } else if resume != nil {
                HStack(spacing: 0) {
                    WidgetLink(media: main) { tile(main) }
                    ChannelGrid(entry: entry, columns: 2)
                }
            } else {
                ChannelGrid(entry: entry, columns: 4)
            }
        } else {
            VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
                AppIcon(name: "play.tv.fill", font: .title2, color: AppColors.accentFill)
                Spacer(minLength: 0)
                AppText("Nothing here yet", font: AppFonts.tileTitle, color: AppColors.onVideo)
                AppText("Watch something in CasaCarTV.", font: AppFonts.caption, color: AppColors.onVideoSecondary)
            }
            .padding(AppDimensions.spaceL)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }

    private func tile(_ media: WidgetMedia) -> some View {
        ResumeTile(media: media, image: entry.image(for: media))
    }
}
