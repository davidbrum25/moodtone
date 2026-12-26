import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)

    // Arena & Silicio #121110 backdrop prevents any white flash before Flutter draws.
    window?.backgroundColor = UIColor(
      red: 18.0 / 255.0,
      green: 17.0 / 255.0,
      blue: 16.0 / 255.0,
      alpha: 1.0
    )

    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }
    for context in connectionOptions.urlContexts {
      appDelegate.handleIncomingURL(context.url)
    }
    for userActivity in connectionOptions.userActivities {
      appDelegate.handleUserActivity(userActivity)
    }
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    super.scene(scene, openURLContexts: URLContexts)

    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }
    for context in URLContexts {
      appDelegate.handleIncomingURL(context.url)
    }
  }

  override func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
    super.scene(scene, continue: userActivity)

    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }
    appDelegate.handleUserActivity(userActivity)
  }
}
