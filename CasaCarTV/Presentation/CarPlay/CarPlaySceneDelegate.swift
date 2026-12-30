import CarPlay
import Combine
import UIKit

/// Shows the app on the car screen: video in the window, buttons and lists on top.
@MainActor
@objc(CarPlaySceneDelegate)
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var container: AppContainer? { (UIApplication.shared.delegate as? AppDelegate)?.container }
    private var carWindow: CPWindow?
    private var controls: CarPlayMapControls?
    private var coordinator: CarPlayBrowserCoordinator?
    private var sessionConfiguration: CPSessionConfiguration?
    private var accentObserver: AnyCancellable?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController,
        to window: CPWindow
    ) {
        guard let container else { return }
        interfaceController.prefersDarkUserInterfaceStyle = true
        let session = CPSessionConfiguration(delegate: self)
        let screen = CarPlayVideoViewController(container: container)
        let coordinator = CarPlayBrowserCoordinator(
            interfaceController: interfaceController,
            sessionConfiguration: session,
            container: container
        )
        let controls = CarPlayMapControls(container: container, coordinator: coordinator) { [weak screen] in screen?.showInfo() }
        window.rootViewController = screen

        accentObserver = container.settings.$accent.sink { [weak window] in window?.traitOverrides.accentChoice = $0 }
        carWindow = window
        sessionConfiguration = session
        self.coordinator = coordinator
        self.controls = controls
        container.store.carPlayMode = .connected

        let isIdle = container.player.currentItem == nil && !container.webApps.isProjectedToCarPlay
        interfaceController.setRootTemplate(controls.template, animated: false) { [weak coordinator] success, _ in
            if success, isIdle { coordinator?.presentBrowser() }
        }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController,
        from window: CPWindow
    ) {
        if container?.webApps.isProjectedToCarPlay == true {
            container?.webApps.bringBackToPhone(pauseWebVideo: false)
        }
        container?.store.carPlayMode = .disconnected
        carWindow?.rootViewController = nil
        carWindow = nil
        accentObserver = nil
        controls = nil
        coordinator = nil
        sessionConfiguration = nil
    }
}

extension CarPlaySceneDelegate: CPSessionConfigurationDelegate {}
