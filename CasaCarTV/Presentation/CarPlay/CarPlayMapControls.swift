import CarPlay
import Combine
import UIKit

/// The buttons floating over the video on the car screen.
@MainActor
final class CarPlayMapControls: NSObject {
    let template = CPMapTemplate()

    private let container: AppContainer
    private let showInfo: () -> Void
    private let dockButton: CPBarButton
    private lazy var playButton = mapButton { $0.togglePlay() }
    private lazy var backButton = mapButton { $0.goBack() }
    private lazy var forwardButton = mapButton { $0.goForward() }
    private lazy var zoomButton = mapButton { $0.toggleZoom() }
    private var cancellables = Set<AnyCancellable>()

    private var isWebActive: Bool { container.webApps.isProjectedToCarPlay }

    init(container: AppContainer, coordinator: CarPlayBrowserCoordinator, showInfo: @escaping () -> Void) {
        self.container = container
        self.showInfo = showInfo
        let settings = container.settings
        dockButton = CPBarButton(title: "") { _ in settings.avoidCarPlayDock.toggle() }
        super.init()

        template.mapDelegate = self
        template.leadingNavigationBarButtons = [
            CPBarButton(title: "Channels") { [weak coordinator] _ in coordinator?.presentBrowser() },
            CPBarButton(title: "Web") { [weak coordinator] _ in coordinator?.presentWebApps() }
        ]
        template.trailingNavigationBarButtons = [dockButton, CPBarButton(title: "Close") { [weak self] _ in self?.close() }]
        template.mapButtons = [playButton, backButton, forwardButton, zoomButton]
        observe()
        refresh()
    }

    // MARK: - Actions

    private func mapButton(_ action: @escaping (CarPlayMapControls) -> Void) -> CPMapButton {
        CPMapButton { [weak self] _ in
            if let self { action(self) }
        }
    }

    private func close() {
        if isWebActive { container.webApps.closeWebSession() } else { container.player.stop() }
    }

    private func togglePlay() {
        if isWebActive { container.webApps.togglePlayPause() } else { container.player.togglePlayPause() }
    }

    private func goBack() { step(-1) }

    private func goForward() { step(1) }

    /// Skips within a zoomed web video, scrolls a web page, or changes channel.
    private func step(_ direction: Int) {
        guard isWebActive else {
            if direction > 0 { container.player.nextItem() } else { container.player.previousItem() }
            showInfo()
            return
        }
        if container.webApps.isVideoZoomed {
            container.webApps.seek(by: Double(direction) * 15)
        } else {
            container.webApps.scrollPage(deltaY: CGFloat(direction) * 360)
        }
    }

    private func toggleZoom() {
        if isWebActive {
            container.webApps.toggleFullscreenVideoFocus()
            showInfo()
        } else {
            container.player.toggleAspectMode()
        }
    }

    // MARK: - State

    private func observe() {
        let player = container.player
        let webApps = container.webApps
        let changes: [AnyPublisher<Void, Never>] = [
            player.$currentItem.map { _ in }.eraseToAnyPublisher(),
            player.$status.map { _ in }.eraseToAnyPublisher(),
            player.$videoGravity.map { _ in }.eraseToAnyPublisher(),
            webApps.$isProjectedToCarPlay.map { _ in }.eraseToAnyPublisher(),
            webApps.$isWebVideoPaused.map { _ in }.eraseToAnyPublisher(),
            webApps.$isVideoZoomed.map { _ in }.eraseToAnyPublisher(),
            container.settings.$avoidCarPlayDock.map { _ in }.eraseToAnyPublisher()
        ]
        // Published values change after they announce it, so read them on the next pass of the main loop.
        Publishers.MergeMany(changes)
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.refresh() }
            .store(in: &cancellables)
    }

    private func refresh() {
        let player = container.player
        let webApps = container.webApps
        let hasVideo = isWebActive || player.currentItem != nil
        template.automaticallyHidesNavigationBar = hasVideo
        template.hidesButtonsWithNavigationBar = hasVideo
        dockButton.title = container.settings.avoidCarPlayDock ? "Full" : "After Dock"

        let isPlaying = isWebActive ? !webApps.isWebVideoPaused : player.status.isPlaying
        let isZoomed = isWebActive ? webApps.isVideoZoomed : player.videoGravity == .resizeAspectFill
        setSymbol(isPlaying ? "pause.fill" : "play.fill", on: playButton)
        setSymbol(isZoomed ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right", on: zoomButton)
        if isWebActive {
            setSymbol(isZoomed ? "gobackward.15" : "chevron.up", on: backButton)
            setSymbol(isZoomed ? "goforward.15" : "chevron.down", on: forwardButton)
        } else {
            setSymbol("backward.end.fill", on: backButton)
            setSymbol("forward.end.fill", on: forwardButton)
        }
    }

    private func setSymbol(_ name: String, on button: CPMapButton) {
        button.image = UIImage(systemName: name)
    }
}

extension CarPlayMapControls: CPMapTemplateDelegate {
    func mapTemplateDidShowPanningInterface(_ mapTemplate: CPMapTemplate) {
        showInfo()
    }
}
