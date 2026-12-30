import SwiftUI
import UIKit

/// Shows the SwiftUI interface on the iPhone.
@MainActor
@objc(PhoneSceneDelegate)
final class PhoneSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene,
              let container = (UIApplication.shared.delegate as? AppDelegate)?.container else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UIHostingController(rootView: RootTabView().dependencies(of: container))
        window.makeKeyAndVisible()
        self.window = window
    }
}
