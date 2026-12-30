import AVFoundation
import CarPlay
import Combine
import UIKit

/// CarPlay scene delegate supporting BOTH:
/// 1. Direct in-app video & Web Apps rendering inside `CPWindow` (`didConnect:to window:`) using `CPMapTemplate` overlays.
/// 2. Standard CarPlay template mode (`didConnect:`) with iOS 26.4+ `CPPlaybackConfiguration` / `CPNowPlayingTemplate`.
@MainActor
@objc(CarPlaySceneDelegate)
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    private var interfaceController: CPInterfaceController?
    private var carWindow: CPWindow?
    private var videoViewController: CarPlayVideoViewController?
    private var mapTemplate: CPMapTemplate?
    private var browserCoordinator: CarPlayBrowserCoordinator?
    private var sessionConfiguration: CPSessionConfiguration?
    private var cancellables = Set<AnyCancellable>()

    private var playPauseButton: CPMapButton?
    private var prevOrBackButton: CPMapButton?
    private var nextOrForwardButton: CPMapButton?
    private var aspectOrZoomButton: CPMapButton?
    private var dockBarButton: CPBarButton?

    // MARK: - Mode A: Direct CarPlay Video Canvas (`CPWindow` + `CPMapTemplate`)

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController,
        to window: CPWindow
    ) {
        self.interfaceController = interfaceController
        self.carWindow = window
        interfaceController.prefersDarkUserInterfaceStyle = true

        let sessionConfig = CPSessionConfiguration(delegate: self)
        self.sessionConfiguration = sessionConfig

        let videoVC = CarPlayVideoViewController()
        self.videoViewController = videoVC
        window.rootViewController = videoVC

        let coordinator = CarPlayBrowserCoordinator(
            interfaceController: interfaceController,
            hasVideoCanvas: true,
            sessionConfiguration: sessionConfig
        )
        self.browserCoordinator = coordinator

        let map = buildVideoOverlayMapTemplate(coordinator: coordinator)
        self.mapTemplate = map
        let isIdle = StreamPlayerManager.shared.currentItem == nil && !WebAppsManager.shared.isProjectedToCarPlay
        map.automaticallyHidesNavigationBar = !isIdle
        map.hidesButtonsWithNavigationBar = !isIdle

        interfaceController.setRootTemplate(map, animated: false) { [weak coordinator] success, _ in
            guard success, isIdle else { return }
            coordinator?.presentBrowser()
        }

        AppStore.shared.carPlayMode = .canvasWindow
        bindPlayerButtons()
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController,
        from window: CPWindow
    ) {
        cleanupCarPlaySession()
    }

    // MARK: - Map Template Overlay Controls

    private func buildVideoOverlayMapTemplate(coordinator: CarPlayBrowserCoordinator) -> CPMapTemplate {
        let map = CPMapTemplate()
        map.mapDelegate = self
        map.automaticallyHidesNavigationBar = true
        map.hidesButtonsWithNavigationBar = true

        let channelsBtn = CPBarButton(title: "Channels") { [weak coordinator] _ in
            coordinator?.presentBrowser()
        }

        let appsBtn = CPBarButton(title: "Apps") { [weak coordinator] _ in
            coordinator?.presentWebApps()
        }

        let dockBtn = CPBarButton(title: AppStore.shared.avoidCarPlayDock ? "Full" : "After Dock") { _ in
            AppStore.shared.avoidCarPlayDock.toggle()
        }
        self.dockBarButton = dockBtn

        let closeBtn = CPBarButton(title: "✕ Close") { _ in
            if WebAppsManager.shared.isProjectedToCarPlay {
                WebAppsManager.shared.closeWebSession()
            } else {
                StreamPlayerManager.shared.stop()
            }
        }

        map.leadingNavigationBarButtons = [channelsBtn, appsBtn]
        map.trailingNavigationBarButtons = [dockBtn, closeBtn]

        let playPause = CPMapButton { _ in
            if WebAppsManager.shared.isProjectedToCarPlay {
                WebAppsManager.shared.togglePlayPause()
            } else {
                StreamPlayerManager.shared.togglePlayPause()
            }
        }
        playPause.image = UIImage(systemName: "play.fill")
        self.playPauseButton = playPause

        let prevOrBack = CPMapButton { [weak self] _ in
            if WebAppsManager.shared.isProjectedToCarPlay {
                if WebAppsManager.shared.isVideoZoomed {
                    WebAppsManager.shared.seek(by: -15)
                } else {
                    WebAppsManager.shared.scrollPage(deltaY: -360)
                }
            } else {
                StreamPlayerManager.shared.previousItem()
                self?.videoViewController?.flashOSD()
            }
        }
        prevOrBack.image = UIImage(systemName: "backward.end.fill")
        self.prevOrBackButton = prevOrBack

        let nextOrForward = CPMapButton { [weak self] _ in
            if WebAppsManager.shared.isProjectedToCarPlay {
                if WebAppsManager.shared.isVideoZoomed {
                    WebAppsManager.shared.seek(by: 15)
                } else {
                    WebAppsManager.shared.scrollPage(deltaY: 360)
                }
            } else {
                StreamPlayerManager.shared.nextItem()
                self?.videoViewController?.flashOSD()
            }
        }
        nextOrForward.image = UIImage(systemName: "forward.end.fill")
        self.nextOrForwardButton = nextOrForward

        let aspectOrZoom = CPMapButton { [weak self] _ in
            if WebAppsManager.shared.isProjectedToCarPlay {
                WebAppsManager.shared.toggleFullscreenVideoFocus()
                self?.videoViewController?.flashOSD()
            } else {
                StreamPlayerManager.shared.toggleAspectMode()
            }
        }
        aspectOrZoom.image = UIImage(systemName: "arrow.up.left.and.arrow.down.right")
        self.aspectOrZoomButton = aspectOrZoom

        map.mapButtons = [playPause, prevOrBack, nextOrForward, aspectOrZoom]
        return map
    }

    private func bindPlayerButtons() {
        cancellables.removeAll()

        StreamPlayerManager.shared.$currentItem
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshMapButtons()
            }
            .store(in: &cancellables)

        StreamPlayerManager.shared.$status
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshMapButtons()
            }
            .store(in: &cancellables)

        StreamPlayerManager.shared.$videoGravity
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshMapButtons()
            }
            .store(in: &cancellables)

        WebAppsManager.shared.$isProjectedToCarPlay
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshMapButtons()
            }
            .store(in: &cancellables)

        WebAppsManager.shared.$isWebVideoPaused
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshMapButtons()
            }
            .store(in: &cancellables)

        WebAppsManager.shared.$isVideoZoomed
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshMapButtons()
            }
            .store(in: &cancellables)

        AppStore.shared.$avoidCarPlayDock
            .receive(on: RunLoop.main)
            .sink { [weak self] avoid in
                self?.dockBarButton?.title = avoid ? "Full" : "After Dock"
            }
            .store(in: &cancellables)
    }

    private func refreshMapButtons() {
        let isWebActive = WebAppsManager.shared.isProjectedToCarPlay
        let isMediaActive = isWebActive || StreamPlayerManager.shared.currentItem != nil
        mapTemplate?.automaticallyHidesNavigationBar = isMediaActive
        mapTemplate?.hidesButtonsWithNavigationBar = isMediaActive

        if isWebActive {
            let isZoomed = WebAppsManager.shared.isVideoZoomed
            playPauseButton?.image = UIImage(systemName: WebAppsManager.shared.isWebVideoPaused ? "play.fill" : "pause.fill")
            prevOrBackButton?.image = UIImage(systemName: isZoomed ? "gobackward.15" : "chevron.up")
            nextOrForwardButton?.image = UIImage(systemName: isZoomed ? "goforward.15" : "chevron.down")
            aspectOrZoomButton?.image = UIImage(
                systemName: isZoomed
                    ? "arrow.down.right.and.arrow.up.left"
                    : "arrow.up.left.and.arrow.down.right"
            )
        } else {
            let status = StreamPlayerManager.shared.status
            switch status {
            case .playing, .buffering, .loading:
                playPauseButton?.image = UIImage(systemName: "pause.fill")
            case .paused, .idle, .failed:
                playPauseButton?.image = UIImage(systemName: "play.fill")
            }
            prevOrBackButton?.image = UIImage(systemName: "backward.end.fill")
            nextOrForwardButton?.image = UIImage(systemName: "forward.end.fill")
            let isFill = StreamPlayerManager.shared.videoGravity == .resizeAspectFill
            aspectOrZoomButton?.image = UIImage(
                systemName: isFill
                    ? "arrow.down.right.and.arrow.up.left"
                    : "arrow.up.left.and.arrow.down.right"
            )
        }
    }

    private func cleanupCarPlaySession() {
        cancellables.removeAll()
        if WebAppsManager.shared.isProjectedToCarPlay {
            WebAppsManager.shared.bringBackToPhone(pauseWebVideo: false)
        }
        carWindow?.rootViewController = nil
        videoViewController = nil
        mapTemplate = nil
        browserCoordinator = nil
        sessionConfiguration = nil
        interfaceController = nil
        carWindow = nil
        AppStore.shared.carPlayMode = .disconnected
    }
}

// MARK: - CPMapTemplateDelegate & CPSessionConfigurationDelegate

extension CarPlaySceneDelegate: CPMapTemplateDelegate {
    func mapTemplateDidShowPanningInterface(_ mapTemplate: CPMapTemplate) {
        videoViewController?.flashOSD()
    }
}

extension CarPlaySceneDelegate: CPSessionConfigurationDelegate {
    func sessionConfiguration(
        _ sessionConfiguration: CPSessionConfiguration,
        limitedUserInterfacesChanged limitedUserInterfaces: CPLimitableUserInterface
    ) {}
}
