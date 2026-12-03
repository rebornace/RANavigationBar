import UIKit
import RANavigationBar
import RANavigationBarSwift

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let appearance = RANavigationBarAppearance.shared()
        appearance.navigationHeight = .statusPlus44
        appearance.liquidGlass = .disabled

        let root = DemoRootViewController()
        let nav = RANavigationController(rootViewController: root)

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = nav
        window.makeKeyAndVisible()
        self.window = window
    }
}
