import Combine
import Foundation

/// The user's library: playlists, the active catalog, favorites and watch history.
@MainActor
final class AppStore: ObservableObject {
    @Published var profiles: [PlaylistProfile]
    @Published var activeProfileID: UUID?
    @Published var catalog: PlaylistCatalog = .empty(for: UUID())
    @Published var favorites: [MediaItem]
    @Published var watchHistory: [WatchHistoryEntry]
    @Published var epgByStreamID: [String: [EPGProgram]] = [:]
    @Published var isSyncing = false
    @Published var syncError: String?
    @Published var carPlayMode: CarPlayConnectionMode = .disconnected

    let storage: LibraryStorage
    let xtream: any XtreamServicing
    let credentials: any CredentialStoring

    var activeProfile: PlaylistProfile? {
        profiles.first(where: { $0.id == activeProfileID })
    }

    var isCarPlayConnected: Bool { carPlayMode == .connected }

    init(storage: LibraryStorage, xtream: any XtreamServicing, credentials: any CredentialStoring) {
        self.storage = storage
        self.xtream = xtream
        self.credentials = credentials
        let savedProfiles = storage.loadProfiles()
        profiles = savedProfiles
        favorites = storage.loadFavorites()
        watchHistory = storage.loadHistory()
        let savedID = storage.loadActiveProfileID()
        activeProfileID = savedProfiles.contains(where: { $0.id == savedID }) ? savedID : savedProfiles.first?.id
        if let activeProfileID {
            Task { await loadSavedCatalog(for: activeProfileID) }
        }
    }

    func loadSavedCatalog(for playlistID: UUID) async {
        if playlistID == DemoStreamsProvider.demoProfileID {
            catalog = DemoStreamsProvider.makeDemoCatalog()
            return
        }
        isSyncing = true
        let saved = await storage.loadCatalog(for: playlistID)
        if activeProfileID == playlistID {
            catalog = saved ?? .empty(for: playlistID)
        }
        isSyncing = false
    }

    // MARK: - Favorites & History

    func isFavorite(_ item: MediaItem) -> Bool {
        favorites.contains(where: { $0.id == item.id })
    }

    func toggleFavorite(_ item: MediaItem) {
        if let idx = favorites.firstIndex(where: { $0.id == item.id }) {
            favorites.remove(at: idx)
        } else {
            favorites.insert(item, at: 0)
        }
        storage.save(favorites: favorites)
    }

    func recordWatchProgress(item: MediaItem, position: Double, duration: Double) {
        let entry = WatchHistoryEntry(
            id: item.id,
            item: item,
            lastWatchedAt: Date(),
            positionSeconds: position,
            durationSeconds: duration
        )
        watchHistory.removeAll { $0.id == item.id }
        watchHistory.insert(entry, at: 0)
        if watchHistory.count > 60 {
            watchHistory = Array(watchHistory.prefix(60))
        }
        storage.save(history: watchHistory)
    }

    func savedResumePosition(for item: MediaItem) -> Double? {
        guard !item.isLive else { return nil }
        guard let entry = watchHistory.first(where: { $0.id == item.id }) else { return nil }
        guard entry.positionSeconds > 15, entry.durationSeconds > 60, entry.progress < 0.94 else { return nil }
        return entry.positionSeconds
    }
}
