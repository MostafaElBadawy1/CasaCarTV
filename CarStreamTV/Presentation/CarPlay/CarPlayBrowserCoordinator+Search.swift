import CarPlay

/// Search with the car's keyboard, which CarPlay disables while driving.
extension CarPlayBrowserCoordinator: CPSearchTemplateDelegate {
    func makeSearchTemplate() -> CPTemplate? {
        guard !sessionConfiguration.limitedUserInterfaces.contains(.keyboard) else {
            showAlert("Search is off while driving. Park to use the keyboard.")
            return nil
        }
        let template = CPSearchTemplate()
        template.delegate = self
        return template
    }

    func searchTemplate(
        _ searchTemplate: CPSearchTemplate,
        updatedSearchText searchText: String,
        completionHandler: @escaping ([CPListItem]) -> Void
    ) {
        let found = CatalogSearch.results(for: searchText, in: store.catalog, limit: 8)
        searchResults.removeAll()
        let mediaRows = (found.channels + found.movies).map { media in
            resultRow(media.title, detail: "\(media.kind.label), \(media.categoryName)", id: media.id, result: .media(media))
        }
        let seriesRows = found.series.map { show in
            resultRow(show.name, detail: "Series, \(show.categoryName)", id: show.id, result: .series(show))
        }
        completionHandler(mediaRows + seriesRows)
    }

    func searchTemplate(_ searchTemplate: CPSearchTemplate, selectedResult item: CPListItem, completionHandler: @escaping () -> Void) {
        guard let id = item.userInfo as? String, let result = searchResults[id] else {
            completionHandler()
            return
        }
        switch result {
        case .media(let media):
            play(media, queue: media.isLive ? store.catalog.liveChannels : store.catalog.movies)
            completionHandler()
        case .series(let show):
            Task { @MainActor in
                await openEpisodes(of: show)
                completionHandler()
            }
        }
    }

    private func resultRow(_ title: String, detail: String, id: String, result: CarPlaySearchResult) -> CPListItem {
        let row = CPListItem(text: title, detailText: detail)
        row.userInfo = id
        searchResults[id] = result
        return row
    }
}
