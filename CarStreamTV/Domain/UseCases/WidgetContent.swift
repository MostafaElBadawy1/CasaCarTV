import Foundation

/// Decides what the widget shows, and which pictures it needs.
struct WidgetContent: Equatable {
    let snapshot: WidgetSnapshot
    let artworkURLs: [String: URL]

    init(favorites: [MediaItem], history: [WatchHistoryEntry], accent: AccentChoice) {
        let home = HomeContent(favorites: favorites, history: history, liveChannels: [])
        let resume = home.continueEntry
        // Without starred channels, the ones watched lately are the next best thing.
        let channels = (home.hasFavoriteChannels ? home.channels : history.map(\.item).filter(\.isLive))
            .filter { $0.id != resume?.id }
            .prefix(WidgetSnapshot.channelLimit)
        snapshot = WidgetSnapshot(
            accent: accent,
            resume: resume.map { entry in
                var media = Self.media(entry.item)
                // Steps of 5% keep the widget from being redrawn for every second watched.
                media.progress = entry.item.isLive || entry.progress < 0.02 ? nil : (entry.progress * 20).rounded() / 20
                return media
            },
            channels: channels.map(Self.media)
        )
        artworkURLs = Dictionary(
            ([resume?.item].compactMap { $0 } + channels).compactMap { item in item.logoURL.map { (item.id, $0) } },
            uniquingKeysWith: { first, _ in first }
        )
    }

    private static func media(_ item: MediaItem) -> WidgetMedia {
        WidgetMedia(id: item.id, title: item.title, detail: item.subtitle ?? item.categoryName, isLive: item.isLive)
    }
}
