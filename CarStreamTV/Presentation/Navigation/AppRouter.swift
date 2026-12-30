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
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()

    init(player: StreamPlayerManager, webApps: WebAppsManager) {
        self.player = player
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

    func open(_ bookmark: WebAppBookmark) {
        webApps.open(bookmark: bookmark)
        tab = .web
    }
}
