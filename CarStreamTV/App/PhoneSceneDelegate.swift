import Combine
import SwiftUI
import UIKit

/// Shows the SwiftUI interface on the iPhone.
@MainActor
@objc(PhoneSceneDelegate)
final class PhoneSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var accentObserver: AnyCancellable?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene,
              let container = (UIApplication.shared.delegate as? AppDelegate)?.container else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UIHostingController(rootView: RootTabView().dependencies(of: container))
        // On the window, so sheets and menus get it too.
        accentObserver = container.settings.$accent.sink { [weak window] in window?.traitOverrides.accentChoice = $0 }
        window.makeKeyAndVisible()
        self.window = window
        open(connectionOptions.urlContexts, in: container)
    }

    func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) {
        guard let container = (UIApplication.shared.delegate as? AppDelegate)?.container else { return }
        open(contexts, in: container)
    }

    private func open(_ contexts: Set<UIOpenURLContext>, in container: AppContainer) {
        guard let link = contexts.lazy.compactMap({ DeepLink(url: $0.url) }).first else { return }
        container.router.open(link)
    }
}
