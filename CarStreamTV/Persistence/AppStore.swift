import Combine
import Foundation

enum CarPlayConnectionMode: String {
    case disconnected = "Not Connected"
    case canvasWindow = "CarPlay Video Canvas (CPWindow)"
    case templateOnly = "CarPlay Template Mode"
}

enum LiveBufferPreset: String, CaseIterable, Identifiable {
    case lowLatency = "low"
    case balanced = "balanced"
    case antiLag = "antilag"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lowLatency: return "Low Latency (4s)"
        case .balanced: return "Smooth / Balanced (10s)"
        case .antiLag: return "Anti-Lag (18s)"
        }
    }

    var seconds: TimeInterval {
        switch self {
        case .lowLatency: return 4.0
        case .balanced: return 10.0
        case .antiLag: return 18.0
        }
    }
}

enum MaxBitratePreset: String, CaseIterable, Identifiable {
    case auto = "auto"
    case high = "high"
    case medium = "medium"
    case dataSaver = "low"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto: return "Auto (Best Available)"
        case .high: return "1080p (~8 Mbps)"
        case .medium: return "720p (~4 Mbps)"
        case .dataSaver: return "480p (~2 Mbps)"
        }
    }

    var bitsPerSecond: Double {
        switch self {
        case .auto: return 0
        case .high: return 8_000_000
        case .medium: return 4_000_000
        case .dataSaver: return 2_000_000
        }
    }
}

@MainActor
final class AppStore: ObservableObject {
    static let shared = AppStore()

    // MARK: - Published State

    @Published var profiles: [PlaylistProfile] = []
    @Published var activeProfileID: UUID?
    @Published var catalog: PlaylistCatalog = .empty(for: UUID())
    @Published var favorites: [MediaItem] = []
    @Published var watchHistory: [WatchHistoryEntry] = []
    @Published var epgByStreamID: [String: [EPGProgram]] = [:]

    @Published var isSyncing = false
    @Published var syncError: String?

    @Published var defaultAspectFill: Bool = true {
        didSet { UserDefaults.standard.set(defaultAspectFill, forKey: Keys.defaultAspectFill) }
    }
    @Published var autoReconnectLive: Bool = true {
        didSet { UserDefaults.standard.set(autoReconnectLive, forKey: Keys.autoReconnectLive) }
    }
    @Published var avoidCarPlayDock: Bool = true {
        didSet { UserDefaults.standard.set(avoidCarPlayDock, forKey: Keys.avoidCarPlayDock) }
    }
    @Published var carPlayPriorityMode: Bool = true {
        didSet { UserDefaults.standard.set(carPlayPriorityMode, forKey: Keys.carPlayPriorityMode) }
    }
    @Published var liveBufferPreset: LiveBufferPreset = .balanced {
        didSet { UserDefaults.standard.set(liveBufferPreset.rawValue, forKey: Keys.liveBufferPreset) }
    }
    @Published var maxBitratePreset: MaxBitratePreset = .auto {
        didSet { UserDefaults.standard.set(maxBitratePreset.rawValue, forKey: Keys.maxBitratePreset) }
    }
    @Published var carPlayMode: CarPlayConnectionMode = .disconnected

    var activeProfile: PlaylistProfile? {
        profiles.first(where: { $0.id == activeProfileID })
    }

    var isCarPlayConnected: Bool {
        carPlayMode != .disconnected
    }

    private enum Keys {
        static let profiles = "carstreamtv.profiles.v1"
        static let activeProfileID = "carstreamtv.activeProfileID.v1"
        static let favorites = "carstreamtv.favorites.v1"
        static let history = "carstreamtv.history.v1"
        static let defaultAspectFill = "carstreamtv.defaultAspectFill.v1"
        static let autoReconnectLive = "carstreamtv.autoReconnectLive.v1"
        static let avoidCarPlayDock = "carstreamtv.avoidCarPlayDock.v1"
        static let carPlayPriorityMode = "carstreamtv.carPlayPriorityMode.v1"
        static let liveBufferPreset = "carstreamtv.liveBufferPreset.v1"
        static let maxBitratePreset = "carstreamtv.maxBitratePreset.v1"
    }

    private let appSupportDir: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        appSupportDir = base.appendingPathComponent("CarStreamTV", isDirectory: true)
        try? FileManager.default.createDirectory(at: appSupportDir, withIntermediateDirectories: true)

        if UserDefaults.standard.object(forKey: Keys.defaultAspectFill) != nil {
            defaultAspectFill = UserDefaults.standard.bool(forKey: Keys.defaultAspectFill)
        }
        if UserDefaults.standard.object(forKey: Keys.autoReconnectLive) != nil {
            autoReconnectLive = UserDefaults.standard.bool(forKey: Keys.autoReconnectLive)
        }
        if UserDefaults.standard.object(forKey: Keys.avoidCarPlayDock) != nil {
            avoidCarPlayDock = UserDefaults.standard.bool(forKey: Keys.avoidCarPlayDock)
        }
        if UserDefaults.standard.object(forKey: Keys.carPlayPriorityMode) != nil {
            carPlayPriorityMode = UserDefaults.standard.bool(forKey: Keys.carPlayPriorityMode)
        }
        if let rawBuf = UserDefaults.standard.string(forKey: Keys.liveBufferPreset),
           let preset = LiveBufferPreset(rawValue: rawBuf) {
            liveBufferPreset = preset
        }
        if let rawBit = UserDefaults.standard.string(forKey: Keys.maxBitratePreset),
           let preset = MaxBitratePreset(rawValue: rawBit) {
            maxBitratePreset = preset
        }

        loadPersistedState()
    }

    // MARK: - Persistence

    private func loadPersistedState() {
        let decoder = JSONDecoder()

        if let data = UserDefaults.standard.data(forKey: Keys.profiles),
           let decoded = try? decoder.decode([PlaylistProfile].self, from: data) {
            profiles = decoded
        }

        if let idStr = UserDefaults.standard.string(forKey: Keys.activeProfileID),
           let uuid = UUID(uuidString: idStr),
           profiles.contains(where: { $0.id == uuid }) {
            activeProfileID = uuid
        } else {
            activeProfileID = profiles.first?.id
        }

        if let data = UserDefaults.standard.data(forKey: Keys.favorites),
           let decoded = try? decoder.decode([MediaItem].self, from: data) {
            favorites = decoded
        }

        if let data = UserDefaults.standard.data(forKey: Keys.history),
           let decoded = try? decoder.decode([WatchHistoryEntry].self, from: data) {
            watchHistory = decoded
        }

        if let activeID = activeProfileID {
            loadCatalogFromDisk(for: activeID)
        }
    }

    private func saveProfiles() {
        if let data = try? JSONEncoder().encode(profiles) {
            UserDefaults.standard.set(data, forKey: Keys.profiles)
        }
        UserDefaults.standard.set(activeProfileID?.uuidString, forKey: Keys.activeProfileID)
    }

    private func saveFavorites() {
        if let data = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(data, forKey: Keys.favorites)
        }
    }

    private func saveHistory() {
        if let data = try? JSONEncoder().encode(watchHistory) {
            UserDefaults.standard.set(data, forKey: Keys.history)
        }
    }

    private func catalogFileURL(for playlistID: UUID) -> URL {
        appSupportDir.appendingPathComponent("catalog_\(playlistID.uuidString).json")
    }

    private func saveCatalogToDisk(_ catalog: PlaylistCatalog) {
        let url = catalogFileURL(for: catalog.playlistID)
        Task.detached(priority: .utility) {
            if let data = try? JSONEncoder().encode(catalog) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    private func loadCatalogFromDisk(for playlistID: UUID) {
        if playlistID == DemoStreamsProvider.demoProfileID {
            catalog = DemoStreamsProvider.makeDemoCatalog()
            return
        }
        let url = catalogFileURL(for: playlistID)
        isSyncing = true
        Task.detached(priority: .userInitiated) {
            let decoded: PlaylistCatalog? = {
                guard let data = try? Data(contentsOf: url) else { return nil }
                return try? JSONDecoder().decode(PlaylistCatalog.self, from: data)
            }()
            await MainActor.run { [weak self] in
                guard let self else { return }
                if self.activeProfileID == playlistID {
                    self.catalog = decoded ?? .empty(for: playlistID)
                }
                self.isSyncing = false
            }
        }
    }

    // MARK: - Playlist CRUD & Sync

    func addOrUpdateXtreamProfile(
        existingID: UUID? = nil,
        name: String,
        serverURL: String,
        username: String,
        password: String,
        preferredLiveFormat: LiveStreamFormat,
        customUserAgent: String
    ) async throws -> PlaylistProfile {
        var profile = PlaylistProfile(
            id: existingID ?? UUID(),
            name: name.nilIfBlank ?? "Xtream Server",
            type: .xtream,
            serverURL: serverURL,
            username: username,
            preferredLiveFormat: preferredLiveFormat,
            customUserAgent: customUserAgent.nilIfBlank ?? "CarStreamTV/1.0"
        )

        let auth = try await XtreamAPIClient.shared.authenticate(profile: profile, password: password)
        profile.accountStatus = auth.userInfo?.status?.value ?? "Active"
        profile.expirationDate = auth.userInfo?.expirationDate
        profile.maxConnections = auth.userInfo?.maxConnections?.value

        KeychainHelper.savePassword(password, for: profile.id)
        upsertProfile(profile)
        await syncProfile(profile)
        return profile
    }

    func addM3UProfile(name: String, urlString: String, rawContent: String? = nil) async throws -> PlaylistProfile {
        let profile = PlaylistProfile(
            name: name.nilIfBlank ?? "M3U Playlist",
            type: .m3u,
            serverURL: urlString,
            username: "",
            preferredLiveFormat: .m3u8,
            lastSyncedAt: Date(),
            accountStatus: "Active"
        )
        let parsed: PlaylistCatalog
        if let rawContent, !rawContent.isEmpty {
            parsed = try M3UParser.parse(content: rawContent, profile: profile)
        } else {
            parsed = try await M3UParser.fetchAndParse(profile: profile)
        }
        upsertProfile(profile)
        catalog = parsed
        saveCatalogToDisk(parsed)
        return profile
    }

    func loadDemoPlaylist() {
        let demoProfile = DemoStreamsProvider.makeDemoProfile()
        upsertProfile(demoProfile)
        let demoCatalog = DemoStreamsProvider.makeDemoCatalog()
        catalog = demoCatalog
        saveCatalogToDisk(demoCatalog)
    }

    private func upsertProfile(_ profile: PlaylistProfile) {
        if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[idx] = profile
        } else {
            profiles.append(profile)
        }
        activeProfileID = profile.id
        saveProfiles()
    }

    func selectProfile(_ profile: PlaylistProfile) async {
        activeProfileID = profile.id
        saveProfiles()
        let url = catalogFileURL(for: profile.id)
        if FileManager.default.fileExists(atPath: url.path) || profile.id == DemoStreamsProvider.demoProfileID {
            loadCatalogFromDisk(for: profile.id)
        } else {
            catalog = .empty(for: profile.id)
            await syncProfile(profile)
        }
    }

    func deleteProfile(_ profile: PlaylistProfile) {
        profiles.removeAll { $0.id == profile.id }
        KeychainHelper.deletePassword(for: profile.id)
        try? FileManager.default.removeItem(at: catalogFileURL(for: profile.id))
        favorites.removeAll { $0.playlistID == profile.id }
        watchHistory.removeAll { $0.item.playlistID == profile.id }
        saveFavorites()
        saveHistory()

        if activeProfileID == profile.id {
            activeProfileID = profiles.first?.id
            if let nextID = activeProfileID {
                loadCatalogFromDisk(for: nextID)
            } else {
                catalog = .empty(for: UUID())
            }
        }
        saveProfiles()
    }

    func syncActiveProfile() async {
        guard let profile = activeProfile else { return }
        await syncProfile(profile)
    }

    func syncProfile(_ profile: PlaylistProfile) async {
        isSyncing = true
        syncError = nil
        defer { isSyncing = false }

        do {
            let newCatalog: PlaylistCatalog
            switch profile.type {
            case .xtream:
                let password = KeychainHelper.loadPassword(for: profile.id) ?? ""
                newCatalog = try await XtreamAPIClient.shared.fetchFullCatalog(profile: profile, password: password)
            case .m3u:
                newCatalog = try await M3UParser.fetchAndParse(profile: profile)
            case .demo:
                newCatalog = DemoStreamsProvider.makeDemoCatalog()
            }

            if activeProfileID == profile.id {
                catalog = newCatalog
            }
            saveCatalogToDisk(newCatalog)

            if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
                profiles[idx].lastSyncedAt = Date()
                saveProfiles()
            }
        } catch {
            syncError = error.localizedDescription
        }
    }

    // MARK: - Details & EPG

    func loadEPGIfNeeded(for item: MediaItem) async -> [EPGProgram] {
        guard item.isLive else { return [] }
        if let cached = epgByStreamID[item.streamID], !cached.isEmpty {
            return cached
        }
        guard let profile = profiles.first(where: { $0.id == item.playlistID }),
              profile.type == .xtream else {
            return []
        }
        let password = KeychainHelper.loadPassword(for: profile.id) ?? ""
        do {
            let programs = try await XtreamAPIClient.shared.fetchShortEPG(
                streamID: item.streamID,
                profile: profile,
                password: password
            )
            epgByStreamID[item.streamID] = programs
            return programs
        } catch {
            return []
        }
    }

    func currentProgram(for item: MediaItem) -> EPGProgram? {
        guard let programs = epgByStreamID[item.streamID] else { return nil }
        return programs.first(where: { $0.isNowPlaying }) ?? programs.first
    }

    func fetchVODDetails(for item: MediaItem) async throws -> VODDetails {
        guard let profile = profiles.first(where: { $0.id == item.playlistID }),
              profile.type == .xtream else {
            return VODDetails(
                item: item,
                plot: item.subtitle,
                cast: nil,
                director: nil,
                genre: item.categoryName,
                duration: nil,
                releaseDate: item.year,
                rating: item.rating,
                backdropURL: item.backdropURL ?? item.logoURL
            )
        }
        let password = KeychainHelper.loadPassword(for: profile.id) ?? ""
        return try await XtreamAPIClient.shared.fetchVODDetails(item: item, profile: profile, password: password)
    }

    func fetchSeriesDetails(for summary: SeriesSummary) async throws -> SeriesDetails {
        guard let profile = profiles.first(where: { $0.id == summary.playlistID }),
              profile.type == .xtream else {
            return SeriesDetails(summary: summary, seasons: [])
        }
        let password = KeychainHelper.loadPassword(for: profile.id) ?? ""
        return try await XtreamAPIClient.shared.fetchSeriesDetails(summary: summary, profile: profile, password: password)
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
        saveFavorites()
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
        saveHistory()
    }

    func savedResumePosition(for item: MediaItem) -> Double? {
        guard !item.isLive else { return nil }
        guard let entry = watchHistory.first(where: { $0.id == item.id }) else { return nil }
        guard entry.positionSeconds > 15, entry.durationSeconds > 60, entry.progress < 0.94 else { return nil }
        return entry.positionSeconds
    }

    // MARK: - Search

    func searchMedia(query: String) -> (live: [MediaItem], movies: [MediaItem], series: [SeriesSummary]) {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return ([], [], []) }

        let live = catalog.liveChannels.filter {
            $0.title.lowercased().contains(q) || $0.categoryName.lowercased().contains(q)
        }
        let movies = catalog.movies.filter {
            $0.title.lowercased().contains(q) || $0.categoryName.lowercased().contains(q)
        }
        let series = catalog.series.filter {
            $0.name.lowercased().contains(q) || $0.categoryName.lowercased().contains(q)
        }
        return (live, movies, series)
    }
}
