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
        let root = DemoRootViewController()
        let nav = RANavigationController(rootViewController: root)
        nav.heightStrategy = .statusPlus44
        nav.liquidGlassMode = .disabled

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = nav
        window.makeKeyAndVisible()
        self.window = window
    }
}
