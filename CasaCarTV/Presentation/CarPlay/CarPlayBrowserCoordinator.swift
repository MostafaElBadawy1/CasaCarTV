import CarPlay
import Combine
import UIKit

/// Builds the lists the user browses on the car screen and starts what they pick.
///
/// CarPlay rules this follows: at most five screens deep, a limited number of rows per list,
/// and a completion handler on every navigation call so failures never raise exceptions.
@MainActor
final class CarPlayBrowserCoordinator: NSObject {
    private static let maximumDepth = 5

    unowned let interfaceController: CPInterfaceController
    let sessionConfiguration: CPSessionConfiguration
    let store: AppStore
    let player: StreamPlayerManager
    let webApps: WebAppsManager
    let imageCache: ImageCache
    var searchResults: [String: CarPlaySearchResult] = [:]
    /// The open Channels list, kept so it can fill in when the playlist finishes loading.
    private weak var channelsTemplate: CPListTemplate?
    private var cancellables = Set<AnyCancellable>()

    init(interfaceController: CPInterfaceController, sessionConfiguration: CPSessionConfiguration, container: AppContainer) {
        self.interfaceController = interfaceController
        self.sessionConfiguration = sessionConfiguration
        store = container.store
        player = container.player
        webApps = container.webApps
        imageCache = container.imageCache
        super.init()
        store.$catalog.map { _ in }
            .merge(with: store.$isSyncing.removeDuplicates().map { _ in })
            .dropFirst(2)
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.refreshChannels() }
            .store(in: &cancellables)
    }

    func presentBrowser() {
        let template = makeChannelsTemplate(page: 0)
        channelsTemplate = template
        push(template)
    }

    private func refreshChannels() {
        guard let channelsTemplate else { return }
        channelsTemplate.emptyViewSubtitleVariants = [emptyChannelsMessage]
        channelsTemplate.updateSections(makeChannelSections(page: 0))
    }

    func play(_ media: MediaItem, queue: [MediaItem]) {
        player.play(item: media, inQueue: queue)
        popToRoot()
    }

    // MARK: - Navigation

    func push(_ template: CPTemplate) {
        guard interfaceController.templates.count >= Self.maximumDepth else {
            interfaceController.pushTemplate(template, animated: true) { _, _ in }
            return
        }
        interfaceController.popTemplate(animated: false) { [weak self] _, _ in
            self?.interfaceController.pushTemplate(template, animated: true) { _, _ in }
        }
    }

    func popToRoot() {
        guard interfaceController.templates.count > 1 else { return }
        interfaceController.popToRootTemplate(animated: true) { _, _ in }
    }

    func showAlert(_ message: String) {
        let dismiss = CPAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.interfaceController.dismissTemplate(animated: true) { _, _ in }
        }
        interfaceController.presentTemplate(CPAlertTemplate(titleVariants: [message], actions: [dismiss]), animated: true) { _, _ in }
    }

    // MARK: - Rows

    /// Rows per list, lower while the car limits long lists.
    var pageSize: Int {
        let limit = CPListTemplate.maximumItemCount
        return sessionConfiguration.limitedUserInterfaces.contains(.lists) ? min(limit, 12) : min(max(limit, 12), 36)
    }

    /// A row that opens another list.
    func folderRow(_ title: String, detail: String, symbol: String, open: @escaping (CarPlayBrowserCoordinator) -> CPTemplate?) -> CPListItem {
        let row = CPListItem(
            text: title,
            detailText: detail,
            image: CarPlaySymbol.image(symbol),
            accessoryImage: nil,
            accessoryType: .disclosureIndicator
        )
        row.handler = { [weak self] _, completion in
            if let self, let template = open(self) { self.push(template) }
            completion()
        }
        return row
    }

    /// A row that does something right away.
    func actionRow(_ title: String, detail: String, symbol: String, action: @escaping (CarPlayBrowserCoordinator) async -> Void) -> CPListItem {
        let row = CPListItem(text: title, detailText: detail, image: CarPlaySymbol.image(symbol))
        row.handler = { [weak self] _, completion in
            Task { @MainActor in
                if let self { await action(self) }
                completion()
            }
        }
        return row
    }

    func playableRow(_ media: MediaItem, queue: [MediaItem]) -> CPListItem {
        let program = media.isLive ? store.currentProgram(for: media)?.title : nil
        let row = actionRow(
            media.title,
            detail: program ?? media.subtitle ?? media.categoryName,
            symbol: media.isLive ? "tv.fill" : "film.fill"
        ) { $0.play(media, queue: queue) }
        row.isPlaying = player.currentItem?.id == media.id
        loadThumbnail(media.logoURL, into: row)
        return row
    }

    func loadThumbnail(_ url: URL?, into row: CPListItem) {
        guard let url else { return }
        let scale = max(interfaceController.carTraitCollection.displayScale, 2)
        Task { [imageCache] in
            if let image = await imageCache.image(for: url, targetSize: CPListItem.maximumImageSize, scale: scale) {
                row.setImage(image)
            }
        }
    }

    // MARK: - Lists

    func mediaTemplate(_ title: String, items: [MediaItem], page: Int = 0) -> CPListTemplate {
        guard !items.isEmpty else { return emptyTemplate(title, message: "Nothing in this category.") }
        let current = ListPage(items, page: page, size: pageSize - 1)
        var rows = current.items.map { playableRow($0, queue: items) }
        if current.remaining > 0 {
            rows.append(moreRow(current.remaining) { $0.mediaTemplate(title, items: items, page: page + 1) })
        }
        return CPListTemplate(title: title, sections: [CPListSection(items: rows)])
    }

    func moreRow(_ remaining: Int, open: @escaping (CarPlayBrowserCoordinator) -> CPTemplate?) -> CPListItem {
        folderRow("More", detail: "\(remaining) more", symbol: "ellipsis.circle", open: open)
    }

    func emptyTemplate(_ title: String, message: String) -> CPListTemplate {
        let template = CPListTemplate(title: title, sections: [])
        template.emptyViewTitleVariants = [title]
        template.emptyViewSubtitleVariants = [message]
        return template
    }
}
