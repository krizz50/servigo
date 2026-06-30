import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        window = UIWindow(windowScene: windowScene)

        // Check saved session
        if let role = UserDefaults.standard.string(forKey: "userRole") {
            let sb: UIStoryboard
            let vcID: String
            if role == "admin" {
                sb = UIStoryboard(name: "admin", bundle: nil)
                vcID = "AdminTabBarVC"
            } else {
                sb = UIStoryboard(name: "cliente", bundle: nil)
                vcID = "ClienteTabBarVC"
            }
            // Try storyboard ID, fall back to initial
            if let vc = sb.instantiateViewController(withIdentifier: vcID) as UIViewController? {
                window?.rootViewController = vc
            } else {
                window?.rootViewController = sb.instantiateInitialViewController()
            }
        } else {
            let sb = UIStoryboard(name: "Main", bundle: nil)
            window?.rootViewController = sb.instantiateInitialViewController()
        }
        window?.makeKeyAndVisible()
    }

    // Called from any VC after login/logout
    static func switchRoot(storyboard sbName: String, identifier: String? = nil) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let sd = scene.delegate as? SceneDelegate,
              let win = sd.window else { return }
        let sb = UIStoryboard(name: sbName, bundle: nil)
        let vc: UIViewController
        if let id = identifier,
           let v = sb.instantiateViewController(withIdentifier: id) as UIViewController? {
            vc = v
        } else {
            vc = sb.instantiateInitialViewController()!
        }
        UIView.transition(with: win, duration: 0.35,
                          options: .transitionCrossDissolve,
                          animations: { win.rootViewController = vc })
    }
}
