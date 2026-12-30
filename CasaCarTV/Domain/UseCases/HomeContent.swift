/// Decides what each Home section shows.
struct HomeContent: Equatable {
    static let channelLimit = 12
    static let recentLimit = 5

    /// The last thing watched, unless it is a movie or episode that has finished.
    let continueEntry: WatchHistoryEntry?
    let channels: [MediaItem]
    /// False when `channels` are only suggestions because nothing live is starred yet.
    let hasFavoriteChannels: Bool
    let savedTitles: [MediaItem]
    let recent: [WatchHistoryEntry]

    init(favorites: [MediaItem], history: [WatchHistoryEntry], liveChannels: [MediaItem]) {
        let starred = favorites.filter(\.isLive)
        hasFavoriteChannels = !starred.isEmpty
        channels = Array((starred.isEmpty ? liveChannels : starred).prefix(Self.channelLimit))
        savedTitles = favorites.filter { !$0.isLive }
        let next = history.first { $0.item.isLive || $0.progress < 0.94 }
        continueEntry = next
        recent = Array(history.lazy.filter { $0.id != next?.id }.prefix(Self.recentLimit))
    }
}
