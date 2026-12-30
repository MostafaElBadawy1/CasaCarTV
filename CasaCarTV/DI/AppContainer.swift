import Combine
import Foundation
import WidgetKit

/// Builds every long-lived object once and connects them. Nothing else creates shared state.
@MainActor
final class AppContainer {
    let settings: AppSettings
    let store: AppStore
    let webApps: WebAppsManager
    let player: StreamPlayerManager
    let imageCache: ImageCache
    let router: AppRouter
    private let widgetPublisher: WidgetPublisher?

    init(
        defaults: UserDefaults = .standard,
        catalogDirectory: URL = LibraryStorage.defaultDirectory,
        xtream: any XtreamServicing = XtreamAPIClient(),
        credentials: any CredentialStoring = KeychainCredentialStore(),
        widgetStorage: WidgetSnapshotStore? = .shared()
    ) {
        let settings = AppSettings(defaults: defaults)
        let imageCache = ImageCache()
        let store = AppStore(
            storage: LibraryStorage(defaults: defaults, directory: catalogDirectory),
            xtream: xtream,
            credentials: credentials
        )
        let webApps = WebAppsManager(bookmarkStorage: BookmarkStorage(defaults: defaults))
        let player = StreamPlayerManager(store: store, settings: settings, imageCache: imageCache)

        // The stream player and the web page share one car screen, so each makes room for the other.
        webApps.isCarPlayConnected = { [weak store] in store?.isCarPlayConnected == true }
        webApps.willTakeCarScreen = { [weak player] in
            guard player?.currentItem != nil else { return }
            player?.stop()
        }
        player.willStartPlayback = { [weak webApps] in
            guard webApps?.isProjectedToCarPlay == true else { return }
            webApps?.bringBackToPhone(pauseWebVideo: true)
        }

        self.settings = settings
        self.imageCache = imageCache
        self.store = store
        self.webApps = webApps
        self.player = player
        router = AppRouter(player: player, webApps: webApps, store: store)
        widgetPublisher = widgetStorage.map { storage in
            WidgetPublisher(
                content: store.$favorites.combineLatest(store.$watchHistory, settings.$accent).map(WidgetContent.init),
                storage: storage,
                imageCache: imageCache,
                reload: { WidgetCenter.shared.reloadAllTimelines() }
            )
        }
    }
}
