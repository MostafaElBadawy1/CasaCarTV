import CarPlay
import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Warm shared singletons so CarPlay has instant access to cached playlists.
        _ = AppStore.shared
        _ = StreamPlayerManager.shared
        return true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if connectingSceneSession.role == .carTemplateApplication {
            return UISceneConfiguration(name: "CarPlaySceneConfiguration", sessionRole: connectingSceneSession.role)
        }
        return UISceneConfiguration(name: "PhoneSceneConfiguration", sessionRole: connectingSceneSession.role)
    }
}
