import Foundation

/// Adding, switching, syncing and removing playlists.
extension AppStore {
    /// Signs in first, so a wrong password never leaves a broken playlist behind.
    @discardableResult
    func addXtreamAccount(_ login: XtreamLogin) async throws -> PlaylistProfile {
        var profile = PlaylistProfile(
            name: login.name.nilIfBlank ?? "Xtream Server",
            type: .xtream,
            serverURL: login.serverURL,
            username: login.username,
            preferredLiveFormat: login.liveFormat
        )

        let account = try await xtream.authenticate(profile: profile, password: login.password)
        profile.accountStatus = account.status
        profile.expirationDate = account.expirationDate
        profile.maxConnections = account.maxConnections

        credentials.savePassword(login.password, for: profile.id)
        upsertProfile(profile)
        await syncProfile(profile)
        return profile
    }

    @discardableResult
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
        storage.save(catalog: parsed)
        return profile
    }

    func loadDemoPlaylist() {
        let demoProfile = DemoStreamsProvider.makeDemoProfile()
        upsertProfile(demoProfile)
        let demoCatalog = DemoStreamsProvider.makeDemoCatalog()
        catalog = demoCatalog
        storage.save(catalog: demoCatalog)
    }

    private func upsertProfile(_ profile: PlaylistProfile) {
        if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[idx] = profile
        } else {
            profiles.append(profile)
        }
        activeProfileID = profile.id
        storage.save(profiles: profiles, activeID: activeProfileID)
    }

    func selectProfile(_ profile: PlaylistProfile) async {
        activeProfileID = profile.id
        storage.save(profiles: profiles, activeID: activeProfileID)
        if storage.hasCatalog(for: profile.id) || profile.id == DemoStreamsProvider.demoProfileID {
            await loadSavedCatalog(for: profile.id)
        } else {
            catalog = .empty(for: profile.id)
            await syncProfile(profile)
        }
    }

    func deleteProfile(_ profile: PlaylistProfile) {
        profiles.removeAll { $0.id == profile.id }
        credentials.deletePassword(for: profile.id)
        storage.deleteCatalog(for: profile.id)
        favorites.removeAll { $0.playlistID == profile.id }
        watchHistory.removeAll { $0.item.playlistID == profile.id }
        storage.save(favorites: favorites)
        storage.save(history: watchHistory)

        if activeProfileID == profile.id {
            activeProfileID = profiles.first?.id
            if let nextID = activeProfileID {
                Task { await loadSavedCatalog(for: nextID) }
            } else {
                catalog = .empty(for: UUID())
            }
        }
        storage.save(profiles: profiles, activeID: activeProfileID)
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
                let password = credentials.loadPassword(for: profile.id) ?? ""
                newCatalog = try await xtream.fetchFullCatalog(profile: profile, password: password)
            case .m3u:
                newCatalog = try await M3UParser.fetchAndParse(profile: profile)
            case .demo:
                newCatalog = DemoStreamsProvider.makeDemoCatalog()
            }

            if activeProfileID == profile.id {
                catalog = newCatalog
            }
            storage.save(catalog: newCatalog)

            if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
                profiles[idx].lastSyncedAt = Date()
                storage.save(profiles: profiles, activeID: activeProfileID)
            }
        } catch {
            syncError = error.localizedDescription
        }
    }
}
