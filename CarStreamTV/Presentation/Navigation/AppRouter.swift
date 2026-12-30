import Combine
import Observation

/// Coordinator: moves between tabs and opens the player, so screens don't need to know about each other.
@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .home
    var isPlayerPresented = false
    /// Changes only when the title changes, so long lists don't redraw every second during playback.
    private(set) var playingItemID: String?

    @ObservationIgnored private let player: StreamPlayerManager
    @ObservationIgnored private let webApps: WebAppsManager
    @ObservationIgnored private let store: AppStore
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()

    init(player: StreamPlayerManager, webApps: WebAppsManager, store: AppStore) {
        self.player = player
        self.store = store
        self.webApps = webApps
        player.$currentItem
            .map { $0?.id }
            .removeDuplicates()
            .sink { [weak self] id in self?.playingItemID = id }
            .store(in: &cancellables)
    }

    /// Starts `item` and shows the player. Reopens the player if `item` is already on.
    func play(_ item: MediaItem, in queue: [MediaItem]) {
        if playingItemID != item.id {
            player.play(item: item, inQueue: queue)
        }
        isPlayerPresented = true
    }

    /// Plays only what is already in the user's favorites or history, whoever sent the link.
    func open(_ link: DeepLink) {
        guard case .play(let id) = link else { return }
        let history = store.watchHistory.map(\.item)
        guard let item = (store.favorites + history).first(where: { $0.id == id }) else { return }
        tab = .home
        play(item, in: (store.isFavorite(item) ? store.favorites : history).filter { $0.isLive == item.isLive })
    }

    func open(_ bookmark: WebAppBookmark) {
        webApps.open(bookmark: bookmark)
        tab = .web
    }
}
