import Flutter
import GodotHost
import UIKit

/// On an iPhone the app opens the new game; holding its icon offers the old one.
class SceneDelegate: FlutterSceneDelegate {
  private static let oldGame = "old-game"

  /// The app starts. The first page asks for `oldGameAsked` later, over the channel. "Old game" chosen while the app
  /// already runs changes nothing: the engine can't be ended, and its sound and the old game would run side by side.
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    if connectionOptions.shortcutItem?.type == SceneDelegate.oldGame {
      GodotHostController.shared.oldGameAsked = true
    }
    // Set here and not in Info.plist, which would offer it on an iPad too. iOS keeps it from the first start on.
    if UIDevice.current.userInterfaceIdiom == .phone {
      UIApplication.shared.shortcutItems = [
        UIApplicationShortcutItem(type: SceneDelegate.oldGame, localizedTitle: "Old game")
      ]
    }
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }
}

/// The app's only screen (set as the custom class in Main.storyboard).
///
/// Orientation: Flutter asks for landscape at run time (gyro mode locks to
/// the side the screen shows). iPhone's Info.plist allows landscape only; on
/// iPad every orientation is listed, as App Store Connect requires for
/// multitasking, and the layout works in any window shape.
///
/// M7 also set `prefersInterfaceOrientationLocked` here (iPadOS 26). It was
/// removed in M8: it locks the window to whatever orientation it opens in, so
/// an iPhone started upright kept a portrait window with the landscape app
/// turned inside it, and the keyboard for the pairing code came up sideways.
class ControllerViewController: FlutterViewController {
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    // Below about this size the controller shows "Make the window bigger"
    // anyway, so don't let a resizable iPad window get smaller. Points.
    view.window?.windowScene?.sizeRestrictions?.minimumSize = CGSize(width: 600, height: 380)
  }
}
