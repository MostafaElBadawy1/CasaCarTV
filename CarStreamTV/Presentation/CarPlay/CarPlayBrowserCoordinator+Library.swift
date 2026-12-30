import CarPlay

/// Channels, movies and series lists.
extension CarPlayBrowserCoordinator {
    private struct FolderStyle {
        let title: String
        let symbol: String
        let categorySymbol: String
    }

    var emptyChannelsMessage: String {
        EmptyChannelsMessage.text(playlistName: store.activeProfile?.name, isLoading: store.isSyncing)
    }

    func makeChannelsTemplate(page: Int) -> CPListTemplate {
        let template = CPListTemplate(title: "Channels", sections: makeChannelSections(page: page))
        template.emptyViewTitleVariants = ["Channels"]
        template.emptyViewSubtitleVariants = [emptyChannelsMessage]
        return template
    }

    func makeChannelSections(page: Int) -> [CPListSection] {
        let catalog = store.catalog
        guard !catalog.liveChannels.isEmpty || !catalog.movies.isEmpty || !catalog.series.isEmpty else { return [] }
        var sections: [CPListSection] = []
        let shortcuts = page == 0 ? makeShortcutRows() : []
        if !shortcuts.isEmpty {
            sections.append(CPListSection(items: shortcuts, header: "Library", sectionIndexTitle: nil))
        }
        if !catalog.liveChannels.isEmpty {
            let rows = categoryRows(
                all: FolderStyle(title: "All Live Channels", symbol: "dot.radiowaves.left.and.right", categorySymbol: "tv"),
                categories: catalog.liveCategories,
                items: catalog.liveChannels,
                page: page
            ) { $0.makeChannelsTemplate(page: page + 1) }
            sections.append(CPListSection(items: rows, header: "Live TV", sectionIndexTitle: nil))
        }
        return sections
    }

    private func makeShortcutRows() -> [CPListItem] {
        let catalog = store.catalog
        var rows = [folderRow("Search", detail: "Live TV, movies and series", symbol: "magnifyingglass") { $0.makeSearchTemplate() }]
        if !store.favorites.isEmpty || !store.watchHistory.isEmpty || store.profiles.count > 1 {
            let detail = "\(store.favorites.count) favorites, \(store.watchHistory.count) recent"
            rows.append(folderRow("Favorites & Recent", detail: detail, symbol: "star.fill") { $0.makeFavoritesTemplate() })
        }
        if !catalog.movies.isEmpty {
            rows.append(folderRow("Movies", detail: "\(catalog.movies.count) titles", symbol: "film") { $0.makeMoviesTemplate(page: 0) })
        }
        if !catalog.series.isEmpty {
            rows.append(folderRow("TV Series", detail: "\(catalog.series.count) shows", symbol: "play.rectangle.on.rectangle") {
                $0.makeSeriesCategoriesTemplate(page: 0)
            })
        }
        return rows
    }

    func makeMoviesTemplate(page: Int) -> CPListTemplate {
        let rows = categoryRows(
            all: FolderStyle(title: "All Movies", symbol: "film.stack", categorySymbol: "film"),
            categories: store.catalog.vodCategories,
            items: store.catalog.movies,
            page: page
        ) { $0.makeMoviesTemplate(page: page + 1) }
        return CPListTemplate(title: "Movies", sections: [CPListSection(items: rows)])
    }

    private func categoryRows(
        all: FolderStyle,
        categories: [MediaCategory],
        items: [MediaItem],
        page: Int,
        next: @escaping (CarPlayBrowserCoordinator) -> CPTemplate?
    ) -> [CPListItem] {
        let grouped = Dictionary(grouping: items, by: \.categoryID)
        // Every page skips the same number of categories, so the size can't depend on the page.
        let current = ListPage(categories, page: page, size: pageSize - 6)
        var rows: [CPListItem] = []
        if page == 0 {
            rows.append(folderRow(all.title, detail: "\(items.count) titles", symbol: all.symbol) { $0.mediaTemplate(all.title, items: items) })
        }
        rows += current.items.map { category in
            let members = grouped[category.id] ?? []
            return folderRow(category.name, detail: "\(members.count) titles", symbol: all.categorySymbol) { $0.mediaTemplate(category.name, items: members) }
        }
        if current.remaining > 0 { rows.append(moreRow(current.remaining, open: next)) }
        return rows
    }

    // MARK: - Series

    func makeSeriesCategoriesTemplate(page: Int) -> CPListTemplate {
        let grouped = Dictionary(grouping: store.catalog.series, by: \.categoryID)
        let current = ListPage(store.catalog.seriesCategories, page: page, size: pageSize - 1)
        var rows = current.items.map { category in
            let shows = grouped[category.id] ?? []
            return folderRow(category.name, detail: "\(shows.count) shows", symbol: "play.rectangle.on.rectangle") {
                $0.makeSeriesTemplate(category.name, shows: shows, page: 0)
            }
        }
        if current.remaining > 0 { rows.append(moreRow(current.remaining) { $0.makeSeriesCategoriesTemplate(page: page + 1) }) }
        return CPListTemplate(title: "Series", sections: [CPListSection(items: rows)])
    }

    private func makeSeriesTemplate(_ title: String, shows: [SeriesSummary], page: Int) -> CPListTemplate {
        let current = ListPage(shows, page: page, size: pageSize - 1)
        var rows = current.items.map { show in
            let row = actionRow(show.name, detail: show.genre ?? show.categoryName, symbol: "tv") { await $0.openEpisodes(of: show) }
            loadThumbnail(show.coverURL, into: row)
            return row
        }
        if current.remaining > 0 { rows.append(moreRow(current.remaining) { $0.makeSeriesTemplate(title, shows: shows, page: page + 1) }) }
        return CPListTemplate(title: title, sections: [CPListSection(items: rows)])
    }

    func openEpisodes(of show: SeriesSummary) async {
        do {
            let seasons = try await store.fetchSeriesDetails(for: show).seasons
            var rowsLeft = pageSize
            var sections: [CPListSection] = []
            for season in seasons.prefix(CPListTemplate.maximumSectionCount) where rowsLeft > 0 {
                let rows = season.episodes.prefix(rowsLeft).map { playableRow($0, queue: season.episodes) }
                rowsLeft -= rows.count
                sections.append(CPListSection(items: rows, header: season.title, sectionIndexTitle: "S\(season.seasonNumber)"))
            }
            push(sections.isEmpty
                ? emptyTemplate(show.name, message: "This show has no episodes yet.")
                : CPListTemplate(title: show.name, sections: sections))
        } catch {
            showAlert("Couldn't load episodes. \(error.localizedDescription)")
        }
    }
}
