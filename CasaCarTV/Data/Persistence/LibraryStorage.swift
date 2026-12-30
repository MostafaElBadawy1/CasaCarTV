import Foundation
import OSLog

/// Saves playlists, favorites, history and catalogs on the device.
@MainActor
struct LibraryStorage {
    /// The app was once called CarStreamTV. Renaming these keys, or the folder below, would lose saved playlists.
    private enum Keys {
        static let profiles = "carstreamtv.profiles.v1"
        static let activeProfileID = "carstreamtv.activeProfileID.v1"
        static let favorites = "carstreamtv.favorites.v1"
        static let history = "carstreamtv.history.v1"
    }

    nonisolated private static let logger = Logger(subsystem: "com.mostafa.CasaCarTV", category: "LibraryStorage")

    private let defaults: UserDefaults
    private let directory: URL

    init(defaults: UserDefaults, directory: URL) {
        self.defaults = defaults
        self.directory = directory
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            Self.logger.error("Could not create the catalog folder: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// The folder used by the shipping app.
    static var defaultDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("CarStreamTV", isDirectory: true)
    }

    // MARK: - Library

    func loadProfiles() -> [PlaylistProfile] { load(Keys.profiles) ?? [] }
    func loadFavorites() -> [MediaItem] { load(Keys.favorites) ?? [] }
    func loadHistory() -> [WatchHistoryEntry] { load(Keys.history) ?? [] }
    func loadActiveProfileID() -> UUID? {
        defaults.string(forKey: Keys.activeProfileID).flatMap(UUID.init(uuidString:))
    }

    func save(profiles: [PlaylistProfile], activeID: UUID?) {
        save(profiles, Keys.profiles)
        defaults.set(activeID?.uuidString, forKey: Keys.activeProfileID)
    }

    func save(favorites: [MediaItem]) { save(favorites, Keys.favorites) }
    func save(history: [WatchHistoryEntry]) { save(history, Keys.history) }

    // MARK: - Catalogs

    func hasCatalog(for playlistID: UUID) -> Bool {
        FileManager.default.fileExists(atPath: catalogURL(for: playlistID).path)
    }

    func deleteCatalog(for playlistID: UUID) {
        guard hasCatalog(for: playlistID) else { return }
        do {
            try FileManager.default.removeItem(at: catalogURL(for: playlistID))
        } catch {
            Self.logger.error("Could not delete a catalog: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Catalogs can hold tens of thousands of titles, so encoding happens off the main thread.
    func save(catalog: PlaylistCatalog) {
        let url = catalogURL(for: catalog.playlistID)
        Task.detached(priority: .utility) {
            do {
                try JSONEncoder().encode(catalog).write(to: url, options: .atomic)
            } catch {
                Self.logger.error("Could not save a catalog: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    func loadCatalog(for playlistID: UUID) async -> PlaylistCatalog? {
        guard hasCatalog(for: playlistID) else { return nil }
        let url = catalogURL(for: playlistID)
        return await Task.detached(priority: .userInitiated) {
            do {
                return try JSONDecoder().decode(PlaylistCatalog.self, from: Data(contentsOf: url))
            } catch {
                Self.logger.error("Could not read a catalog: \(error.localizedDescription, privacy: .public)")
                return nil
            }
        }.value
    }

    // MARK: - Helpers

    private func catalogURL(for playlistID: UUID) -> URL {
        directory.appendingPathComponent("catalog_\(playlistID.uuidString).json")
    }

    private func load<Value: Decodable>(_ key: String) -> Value? {
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(Value.self, from: data)
        } catch {
            Self.logger.error("Could not read \(key, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func save<Value: Encodable>(_ value: Value, _ key: String) {
        do {
            defaults.set(try JSONEncoder().encode(value), forKey: key)
        } catch {
            Self.logger.error("Could not save \(key, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
    }
}
