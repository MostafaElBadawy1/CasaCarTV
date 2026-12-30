import CarPlay
import CoreMedia
import UIKit

/// Builds and manages CarPlay browse templates (Live TV, Movies, Series, Favorites, Apps, Search)
/// strictly following Apple CarPlay rules:
/// - Never pushes `CPTabBarTemplate` onto a navigation stack (only used as root in template-only mode).
/// - Always supplies completion handlers to `CPInterfaceController` so CarPlay never raises uncaught exceptions.
/// - Respects CarPlay's 5-template max stack depth and dynamic list item caps.
@MainActor
final class CarPlayBrowserCoordinator: NSObject {

    private unowned let interfaceController: CPInterfaceController
    private let hasVideoCanvas: Bool
    private let sessionConfiguration: CPSessionConfiguration
    private let store = AppStore.shared
    private let playerManager = StreamPlayerManager.shared

    private var searchResultsMap: [String: Any] = [:]

    init(
        interfaceController: CPInterfaceController,
        hasVideoCanvas: Bool,
        sessionConfiguration: CPSessionConfiguration
    ) {
        self.interfaceController = interfaceController
        self.hasVideoCanvas = hasVideoCanvas
        self.sessionConfiguration = sessionConfiguration
        super.init()
    }

    // MARK: - Root Tab Bar (Used ONLY as Root in Template-Only Mode)

    func makeBrowserTabBarTemplate() -> CPTabBarTemplate {
        let liveTab = makeLiveCategoriesTemplate(page: 0, includeLibraryShortcuts: false)
        liveTab.tabTitle = "Live TV"
        liveTab.tabImage = UIImage(systemName: "tv")

        let moviesTab = makeVODCategoriesTemplate(page: 0)
        moviesTab.tabTitle = "Movies"
        moviesTab.tabImage = UIImage(systemName: "film")

        let seriesTab = makeSeriesCategoriesTemplate(page: 0)
        seriesTab.tabTitle = "Series"
        seriesTab.tabImage = UIImage(systemName: "play.rectangle.on.rectangle")

        let favoritesTab = makeFavoritesAndSourcesTemplate()
        favoritesTab.tabTitle = "Favorites"
        favoritesTab.tabImage = UIImage(systemName: "star.fill")

        return CPTabBarTemplate(templates: [liveTab, moviesTab, seriesTab, favoritesTab])
    }

    // MARK: - Pushed Browser Entry Points (Canvas / CPMapTemplate Mode)

    /// Pushes a `CPListTemplate` hub (never `CPTabBarTemplate`, which CarPlay forbids pushing!).
    func presentBrowser() {
        let hub = makeLiveCategoriesTemplate(page: 0, includeLibraryShortcuts: true)
        safePush(hub)
    }

    func presentWebApps() {
        let webManager = WebAppsManager.shared
        var sections: [CPListSection] = []

        if webManager.hasLoadedPage {
            let resumeItem = CPListItem(
                text: webManager.currentTitle.nilIfBlank ?? "Current Web Page",
                detailText: webManager.isProjectedToCarPlay ? "Currently on CarPlay • Tap to view" : "Open on iPhone • Tap to project to CarPlay",
                image: UIImage(systemName: "play.display")
            )
            resumeItem.handler = { [weak self] _, completion in
                webManager.sendToCarPlay()
                self?.safePopToRoot()
                completion()
            }
            sections.append(CPListSection(items: [resumeItem], header: "Active Web Session", sectionIndexTitle: nil))
        }

        let appRows: [CPListItem] = webManager.allBookmarks.prefix(effectivePageSize()).map { app in
            let row = CPListItem(
                text: app.name,
                detailText: app.urlString,
                image: UIImage(systemName: app.symbolName)
            )
            row.handler = { [weak self] _, completion in
                webManager.open(bookmark: app, projectImmediately: true)
                self?.safePopToRoot()
                completion()
            }
            return row
        }
        sections.append(CPListSection(items: appRows, header: "Web Apps (Saved Logins)", sectionIndexTitle: nil))

        let template = CPListTemplate(title: "Apps & Web", sections: sections)
        safePush(template)
    }

    func presentSearch() {
        if sessionConfiguration.limitedUserInterfaces.contains(.keyboard) {
            let alert = CPAlertTemplate(
                titleVariants: ["Search is disabled while driving. Park your vehicle to use the keyboard."],
                actions: [CPAlertAction(title: "OK", style: .default) { _ in }]
            )
            interfaceController.presentTemplate(alert, animated: true) { _, _ in }
            return
        }
        let searchTemplate = CPSearchTemplate()
        searchTemplate.delegate = self
        safePush(searchTemplate)
    }

    // MARK: - Live TV & Channels Hub

    private func makeLiveCategoriesTemplate(page: Int, includeLibraryShortcuts: Bool) -> CPListTemplate {
        let categories = store.catalog.liveCategories
        let allChannels = store.catalog.liveChannels
        let allMovies = store.catalog.movies
        let allSeries = store.catalog.series

        if allChannels.isEmpty && allMovies.isEmpty && allSeries.isEmpty {
            return makeEmptyListTemplate(
                title: "Channels",
                emptyMessage: store.activeProfile == nil
                    ? "Open VeloTV on your iPhone to add an Xtream Codes or M3U playlist."
                    : "No channels loaded yet in \(store.activeProfile?.name ?? "playlist")."
            )
        }

        let maxTotal = effectivePageSize()
        var sections: [CPListSection] = []
        var usedCount = 0

        if includeLibraryShortcuts && page == 0 {
            var quickItems: [CPListItem] = []

            let searchRow = CPListItem(
                text: "Search",
                detailText: "Live TV, Movies & Series",
                image: UIImage(systemName: "magnifyingglass"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            searchRow.handler = { [weak self] _, completion in
                self?.presentSearch()
                completion()
            }
            quickItems.append(searchRow)

            if !store.favorites.isEmpty || !store.watchHistory.isEmpty || store.profiles.count > 1 {
                let favRow = CPListItem(
                    text: "Favorites & Recent",
                    detailText: "\(store.favorites.count) favorites • \(store.watchHistory.count) recent",
                    image: UIImage(systemName: "star.fill"),
                    accessoryImage: nil,
                    accessoryType: .disclosureIndicator
                )
                favRow.handler = { [weak self] _, completion in
                    guard let self else { completion(); return }
                    self.safePush(self.makeFavoritesAndSourcesTemplate())
                    completion()
                }
                quickItems.append(favRow)
            }

            if !allMovies.isEmpty {
                let moviesRow = CPListItem(
                    text: "Movies",
                    detailText: "\(allMovies.count) titles",
                    image: UIImage(systemName: "film"),
                    accessoryImage: nil,
                    accessoryType: .disclosureIndicator
                )
                moviesRow.handler = { [weak self] _, completion in
                    guard let self else { completion(); return }
                    self.safePush(self.makeVODCategoriesTemplate(page: 0))
                    completion()
                }
                quickItems.append(moviesRow)
            }

            if !allSeries.isEmpty {
                let seriesRow = CPListItem(
                    text: "TV Series",
                    detailText: "\(allSeries.count) shows",
                    image: UIImage(systemName: "play.rectangle.on.rectangle"),
                    accessoryImage: nil,
                    accessoryType: .disclosureIndicator
                )
                seriesRow.handler = { [weak self] _, completion in
                    guard let self else { completion(); return }
                    self.safePush(self.makeSeriesCategoriesTemplate(page: 0))
                    completion()
                }
                quickItems.append(seriesRow)
            }

            sections.append(CPListSection(items: quickItems, header: "Library", sectionIndexTitle: nil))
            usedCount += quickItems.count
        }

        if !allChannels.isEmpty {
            let grouped = Dictionary(grouping: allChannels, by: \.categoryID)
            var liveItems: [CPListItem] = []

            if page == 0 {
                let allItem = CPListItem(
                    text: "All Live Channels",
                    detailText: "\(allChannels.count) channels",
                    image: UIImage(systemName: "dot.radiowaves.left.and.right"),
                    accessoryImage: nil,
                    accessoryType: .disclosureIndicator
                )
                allItem.handler = { [weak self] _, completion in
                    guard let self else { completion(); return }
                    self.safePush(self.makeMediaListTemplate(title: "All Live Channels", items: allChannels, page: 0))
                    completion()
                }
                liveItems.append(allItem)
            }

            let remainingSlots = max(2, maxTotal - usedCount - liveItems.count - 1)
            let start = page * remainingSlots
            let slice = Array(categories.dropFirst(start).prefix(remainingSlots))

            for category in slice {
                let channelsInCat = grouped[category.id] ?? []
                let row = CPListItem(
                    text: category.name,
                    detailText: "\(channelsInCat.count) channels",
                    image: UIImage(systemName: "tv"),
                    accessoryImage: nil,
                    accessoryType: .disclosureIndicator
                )
                row.handler = { [weak self] _, completion in
                    guard let self else { completion(); return }
                    self.safePush(self.makeMediaListTemplate(title: category.name, items: channelsInCat, page: 0))
                    completion()
                }
                liveItems.append(row)
            }

            if start + slice.count < categories.count {
                let nextRow = CPListItem(
                    text: "More Live Categories (Page \(page + 2))",
                    detailText: "\(categories.count - (start + slice.count)) remaining",
                    image: UIImage(systemName: "ellipsis.circle"),
                    accessoryImage: nil,
                    accessoryType: .disclosureIndicator
                )
                nextRow.handler = { [weak self] _, completion in
                    guard let self else { completion(); return }
                    let nextTemplate = self.makeLiveCategoriesTemplate(page: page + 1, includeLibraryShortcuts: false)
                    self.safePush(nextTemplate)
                    completion()
                }
                liveItems.append(nextRow)
            }

            sections.append(CPListSection(items: liveItems, header: "Live TV", sectionIndexTitle: nil))
        }

        return CPListTemplate(title: page == 0 ? "Channels" : "Live Categories (\(page + 1))", sections: sections)
    }

    // MARK: - Movies (VOD) Templates

    private func makeVODCategoriesTemplate(page: Int) -> CPListTemplate {
        let categories = store.catalog.vodCategories
        let allMovies = store.catalog.movies

        if allMovies.isEmpty {
            return makeEmptyListTemplate(
                title: "Movies",
                emptyMessage: "No Movies (VOD) available in this playlist."
            )
        }

        let grouped = Dictionary(grouping: allMovies, by: \.categoryID)
        let maxItems = effectivePageSize()
        var items: [CPListItem] = []

        if page == 0 {
            let allItem = CPListItem(
                text: "All Movies",
                detailText: "\(allMovies.count) titles",
                image: UIImage(systemName: "film.stack"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            allItem.handler = { [weak self] _, completion in
                guard let self else { completion(); return }
                self.safePush(self.makeMediaListTemplate(title: "All Movies", items: allMovies, page: 0))
                completion()
            }
            items.append(allItem)
        }

        let slots = max(1, maxItems - items.count - 1)
        let start = page * slots
        let slice = Array(categories.dropFirst(start).prefix(slots))

        for category in slice {
            let moviesInCat = grouped[category.id] ?? []
            let row = CPListItem(
                text: category.name,
                detailText: "\(moviesInCat.count) movies",
                image: UIImage(systemName: "film"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            row.handler = { [weak self] _, completion in
                guard let self else { completion(); return }
                self.safePush(self.makeMediaListTemplate(title: category.name, items: moviesInCat, page: 0))
                completion()
            }
            items.append(row)
        }

        if start + slice.count < categories.count {
            let nextRow = CPListItem(
                text: "More Movie Categories",
                detailText: "\(categories.count - (start + slice.count)) remaining",
                image: UIImage(systemName: "ellipsis.circle"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            nextRow.handler = { [weak self] _, completion in
                guard let self else { completion(); return }
                self.safePush(self.makeVODCategoriesTemplate(page: page + 1))
                completion()
            }
            items.append(nextRow)
        }

        return CPListTemplate(title: "Movies", sections: [CPListSection(items: items)])
    }

    // MARK: - Series Templates

    private func makeSeriesCategoriesTemplate(page: Int) -> CPListTemplate {
        let categories = store.catalog.seriesCategories
        let allSeries = store.catalog.series

        if allSeries.isEmpty {
            return makeEmptyListTemplate(
                title: "Series",
                emptyMessage: "No TV Series available in this playlist."
            )
        }

        let grouped = Dictionary(grouping: allSeries, by: \.categoryID)
        let maxItems = effectivePageSize()
        let slots = max(1, maxItems - 1)
        let start = page * slots
        let slice = Array(categories.dropFirst(start).prefix(slots))

        var items: [CPListItem] = slice.map { category in
            let list = grouped[category.id] ?? []
            let row = CPListItem(
                text: category.name,
                detailText: "\(list.count) series",
                image: UIImage(systemName: "play.rectangle.on.rectangle"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            row.handler = { [weak self] _, completion in
                guard let self else { completion(); return }
                self.safePush(self.makeSeriesListTemplate(title: category.name, series: list, page: 0))
                completion()
            }
            return row
        }

        if start + slice.count < categories.count {
            let nextRow = CPListItem(
                text: "More Series Categories",
                detailText: "\(categories.count - (start + slice.count)) remaining",
                image: UIImage(systemName: "ellipsis.circle"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            nextRow.handler = { [weak self] _, completion in
                guard let self else { completion(); return }
                self.safePush(self.makeSeriesCategoriesTemplate(page: page + 1))
                completion()
            }
            items.append(nextRow)
        }

        return CPListTemplate(title: "Series", sections: [CPListSection(items: items)])
    }

    private func makeSeriesListTemplate(title: String, series: [SeriesSummary], page: Int) -> CPListTemplate {
        let maxItems = effectivePageSize()
        let slots = max(1, maxItems - 1)
        let start = page * slots
        let slice = Array(series.dropFirst(start).prefix(slots))

        var rows: [CPListItem] = slice.map { show in
            let row = CPListItem(
                text: show.name,
                detailText: show.rating.map { "★ \($0) • \(show.categoryName)" } ?? show.categoryName,
                image: UIImage(systemName: "tv.and.mediabox"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            loadThumbnail(url: show.coverURL, into: row)
            row.handler = { [weak self] _, completion in
                guard let self else { completion(); return }
                Task { @MainActor in
                    await self.pushSeriesEpisodesTemplate(for: show)
                    completion()
                }
            }
            return row
        }

        if start + slice.count < series.count {
            let nextRow = CPListItem(
                text: "Next Page (\(page + 2))",
                detailText: "\(series.count - (start + slice.count)) more series",
                image: UIImage(systemName: "chevron.right.circle"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            nextRow.handler = { [weak self] _, completion in
                guard let self else { completion(); return }
                self.safePush(self.makeSeriesListTemplate(title: title, series: series, page: page + 1))
                completion()
            }
            rows.append(nextRow)
        }

        return CPListTemplate(title: title, sections: [CPListSection(items: rows)])
    }

    private func pushSeriesEpisodesTemplate(for show: SeriesSummary) async {
        do {
            let details = try await store.fetchSeriesDetails(for: show)
            let maxSections = min(details.seasons.count, CPListTemplate.maximumSectionCount)
            var sections: [CPListSection] = []
            let maxItemsTotal = effectivePageSize()
            var usedItems = 0

            for season in details.seasons.prefix(maxSections) {
                guard usedItems < maxItemsTotal else { break }
                let remaining = maxItemsTotal - usedItems
                let epSlice = Array(season.episodes.prefix(remaining))
                let cpItems = epSlice.map { makePlayableListItem($0, queue: season.episodes) }
                usedItems += cpItems.count
                sections.append(CPListSection(items: cpItems, header: season.title, sectionIndexTitle: "S\(season.seasonNumber)"))
            }

            if sections.isEmpty {
                safePush(makeEmptyListTemplate(title: show.name, emptyMessage: "No episodes returned by server."))
            } else {
                safePush(CPListTemplate(title: show.name, sections: sections))
            }
        } catch {
            let alert = CPAlertTemplate(
                titleVariants: ["Could not load episodes: \(error.localizedDescription)"],
                actions: [CPAlertAction(title: "OK", style: .default) { _ in }]
            )
            interfaceController.presentTemplate(alert, animated: true) { _, _ in }
        }
    }

    // MARK: - Favorites, Recent & Playlists

    private func makeFavoritesAndSourcesTemplate() -> CPListTemplate {
        var sections: [CPListSection] = []

        if !store.favorites.isEmpty {
            let favSlice = Array(store.favorites.prefix(max(4, effectivePageSize() / 2)))
            let favItems = favSlice.map { makePlayableListItem($0, queue: store.favorites) }
            sections.append(CPListSection(items: favItems, header: "Favorites", sectionIndexTitle: nil))
        }

        if !store.watchHistory.isEmpty {
            let recentItems = store.watchHistory.prefix(6).map { entry in
                makePlayableListItem(entry.item, queue: store.watchHistory.map(\.item))
            }
            sections.append(CPListSection(items: Array(recentItems), header: "Recently Watched", sectionIndexTitle: nil))
        }

        if !store.profiles.isEmpty {
            let sourceRows: [CPListItem] = store.profiles.prefix(6).map { profile in
                let isActive = profile.id == store.activeProfileID
                let row = CPListItem(
                    text: profile.name,
                    detailText: isActive ? "Active • \(profile.type.rawValue)" : profile.type.rawValue,
                    image: UIImage(systemName: isActive ? "checkmark.circle.fill" : "server.rack")
                )
                row.handler = { [weak self] _, completion in
                    guard let self else { completion(); return }
                    Task { @MainActor in
                        await self.store.selectProfile(profile)
                        completion()
                        self.safePopToRoot()
                    }
                }
                return row
            }
            sections.append(CPListSection(items: sourceRows, header: "Playlists", sectionIndexTitle: nil))
        }

        if sections.isEmpty {
            return makeEmptyListTemplate(
                title: "Favorites",
                emptyMessage: "Star channels or add playlists on your iPhone to see them here."
            )
        }

        return CPListTemplate(title: "Favorites", sections: sections)
    }

    // MARK: - Media List Builder (Paginated)

    private func makeMediaListTemplate(title: String, items: [MediaItem], page: Int) -> CPListTemplate {
        if items.isEmpty {
            return makeEmptyListTemplate(title: title, emptyMessage: "No streams in this category.")
        }

        let maxItems = effectivePageSize()
        let slots = max(1, maxItems - 1)
        let start = page * slots
        let slice = Array(items.dropFirst(start).prefix(slots))

        var rows = slice.map { makePlayableListItem($0, queue: items) }

        if start + slice.count < items.count {
            let nextRow = CPListItem(
                text: "Next Page (Page \(page + 2))",
                detailText: "\(items.count - (start + slice.count)) more",
                image: UIImage(systemName: "chevron.right.circle"),
                accessoryImage: nil,
                accessoryType: .disclosureIndicator
            )
            nextRow.handler = { [weak self] _, completion in
                guard let self else { completion(); return }
                let nextTemplate = self.makeMediaListTemplate(title: title, items: items, page: page + 1)
                self.safePush(nextTemplate)
                completion()
            }
            rows.append(nextRow)
        }

        return CPListTemplate(title: title, sections: [CPListSection(items: rows)])
    }

    private func makePlayableListItem(_ media: MediaItem, queue: [MediaItem]) -> CPListItem {
        let epgSubtitle = media.isLive ? store.currentProgram(for: media)?.title : nil
        let detail = epgSubtitle ?? media.subtitle ?? media.categoryName
        let placeholderSymbol = media.isLive ? "tv.fill" : "film.fill"

        let row = CPListItem(
            text: media.title,
            detailText: detail,
            image: UIImage(systemName: placeholderSymbol)
        )
        row.isPlaying = (playerManager.currentItem?.id == media.id)

        if !hasVideoCanvas {
            if #available(iOS 26.4, *) {
                let presentation: CPPlaybackConfiguration.Presentation = sessionConfiguration.supportsVideoPlayback ? .video : .audio
                row.playbackConfiguration = CPPlaybackConfiguration(
                    preferredPresentation: presentation,
                    playbackAction: .play,
                    elapsedTime: .zero,
                    duration: .zero
                )
            }
        }

        loadThumbnail(url: media.logoURL, into: row)

        row.handler = { [weak self] _, completion in
            guard let self else { completion(); return }
            self.playFromCarPlay(media: media, queue: queue)
            completion()
        }
        return row
    }

    private func playFromCarPlay(media: MediaItem, queue: [MediaItem]) {
        playerManager.play(item: media, inQueue: queue)

        if hasVideoCanvas {
            safePopToRoot()
        } else {
            if interfaceController.topTemplate !== CPNowPlayingTemplate.shared {
                safePush(CPNowPlayingTemplate.shared)
            }
        }
    }

    // MARK: - Safe Stack Helpers (Respects Max 5 Template Depth)

    private func safePush(_ template: CPTemplate) {
        // CarPlay Navigation apps allow a maximum of 5 templates in the stack (including root).
        // If we are already at depth 5 (e.g. deep pagination), pop one level first before pushing.
        if interfaceController.templates.count >= 5 {
            interfaceController.popTemplate(animated: false) { [weak self] _, _ in
                self?.interfaceController.pushTemplate(template, animated: true) { _, _ in }
            }
        } else {
            interfaceController.pushTemplate(template, animated: true) { _, _ in }
        }
    }

    private func safePopToRoot() {
        guard interfaceController.templates.count > 1 else { return }
        interfaceController.popToRootTemplate(animated: true) { _, _ in }
    }

    // MARK: - Helpers

    private func effectivePageSize() -> Int {
        let cap = CPListTemplate.maximumItemCount
        if sessionConfiguration.limitedUserInterfaces.contains(.lists) {
            return min(cap, 12)
        }
        return min(max(cap, 12), 36)
    }

    private func makeEmptyListTemplate(title: String, emptyMessage: String) -> CPListTemplate {
        let template = CPListTemplate(title: title, sections: [])
        template.emptyViewTitleVariants = [title]
        template.emptyViewSubtitleVariants = [emptyMessage]
        return template
    }

    private func loadThumbnail(url: URL?, into item: CPListItem) {
        guard let url else { return }
        let scale = max(interfaceController.carTraitCollection.displayScale, 2.0)
        let size = CPListItem.maximumImageSize
        Task {
            if let image = await ImageCache.shared.image(for: url, targetSize: size, scale: scale) {
                item.setImage(image)
            }
        }
    }
}

// MARK: - CPSearchTemplateDelegate

extension CarPlayBrowserCoordinator: CPSearchTemplateDelegate {
    func searchTemplate(_ searchTemplate: CPSearchTemplate, updatedSearchText searchText: String, completionHandler: @escaping ([CPListItem]) -> Void) {
        searchResultsMap.removeAll()
        let results = store.searchMedia(query: searchText)
        var listItems: [CPListItem] = []

        for channel in results.live.prefix(8) {
            let item = CPListItem(text: channel.title, detailText: "Live TV • \(channel.categoryName)", image: UIImage(systemName: "tv.fill"))
            let key = "live_\(channel.id)"
            item.userInfo = key
            searchResultsMap[key] = channel
            listItems.append(item)
        }

        for movie in results.movies.prefix(6) {
            let item = CPListItem(text: movie.title, detailText: "Movie • \(movie.categoryName)", image: UIImage(systemName: "film.fill"))
            let key = "vod_\(movie.id)"
            item.userInfo = key
            searchResultsMap[key] = movie
            listItems.append(item)
        }

        for show in results.series.prefix(6) {
            let item = CPListItem(text: show.name, detailText: "Series • \(show.categoryName)", image: UIImage(systemName: "play.rectangle.on.rectangle"))
            let key = "series_\(show.id)"
            item.userInfo = key
            searchResultsMap[key] = show
            listItems.append(item)
        }

        completionHandler(listItems)
    }

    func searchTemplate(_ searchTemplate: CPSearchTemplate, selectedResult item: CPListItem, completionHandler: @escaping () -> Void) {
        guard let key = item.userInfo as? String, let target = searchResultsMap[key] else {
            completionHandler()
            return
        }

        if let media = target as? MediaItem {
            let queue = media.isLive ? store.catalog.liveChannels : store.catalog.movies
            playFromCarPlay(media: media, queue: queue)
            completionHandler()
        } else if let show = target as? SeriesSummary {
            Task { @MainActor in
                await pushSeriesEpisodesTemplate(for: show)
                completionHandler()
            }
        } else {
            completionHandler()
        }
    }
}
