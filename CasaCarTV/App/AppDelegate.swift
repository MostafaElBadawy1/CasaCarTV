import CarPlay
import UIKit

/// Owns the app's shared objects so the phone and car screens use the same ones.
@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    private(set) lazy var container = AppContainer()

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let isCar = connectingSceneSession.role == .carTemplateApplication
        return UISceneConfiguration(
            name: isCar ? "CarPlaySceneConfiguration" : "PhoneSceneConfiguration",
            sessionRole: connectingSceneSession.role
        )
    }
}
