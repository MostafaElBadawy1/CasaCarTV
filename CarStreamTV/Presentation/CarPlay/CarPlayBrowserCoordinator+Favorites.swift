import CarPlay

/// Favorites, recently watched and playlist switching.
extension CarPlayBrowserCoordinator {
    func makeFavoritesTemplate() -> CPListTemplate {
        var sections: [CPListSection] = []
        if !store.favorites.isEmpty {
            let rows = store.favorites.prefix(pageSize / 2).map { playableRow($0, queue: store.favorites) }
            sections.append(CPListSection(items: rows, header: "Favorites", sectionIndexTitle: nil))
        }
        if !store.watchHistory.isEmpty {
            let recent = store.watchHistory.map(\.item)
            let rows = recent.prefix(6).map { playableRow($0, queue: recent) }
            sections.append(CPListSection(items: rows, header: "Recently Watched", sectionIndexTitle: nil))
        }
        if !store.profiles.isEmpty {
            sections.append(CPListSection(items: store.profiles.prefix(6).map(playlistRow), header: "Playlists", sectionIndexTitle: nil))
        }
        guard !sections.isEmpty else {
            return emptyTemplate("Favorites", message: "Star channels on your iPhone to see them here.")
        }
        return CPListTemplate(title: "Favorites", sections: sections)
    }

    private func playlistRow(_ profile: PlaylistProfile) -> CPListItem {
        let isActive = profile.id == store.activeProfileID
        return actionRow(
            profile.name,
            detail: isActive ? "Active, \(profile.type.rawValue)" : profile.type.rawValue,
            symbol: isActive ? "checkmark.circle.fill" : "server.rack"
        ) {
            await $0.store.selectProfile(profile)
            $0.popToRoot()
        }
    }
}
