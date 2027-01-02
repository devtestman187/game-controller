// Not yet run on an iPad. No test on a PC runs it, so a change needs a device check.
import UIKit

/// The new game is made for landscape: an iPad's window is asked not to go below this, in points. An iPhone has no
/// size restrictions. iPadOS may still give an upright window; the pages then keep to a landscape band.
enum GodotWindowSize {
    static func keepWide() {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            windowScene.sizeRestrictions?.minimumSize = CGSize(width: 800, height: 500)
        }
    }
}
