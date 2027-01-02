// Built and run on an iPhone. No test on a PC runs it, so a change needs a device check.
//
// The loading cover: one full-size view added to the app's window (not to the view Godot is shown in, because showing
// Godot brings its view to the front of that one). Every method runs on the main thread. There are two:
// - The new game's: its loading page as a still picture (four faces on paper), with a turning wheel and no words.
// - The old map's: a picture, and in the lower part a dark panel with the words and a wheel.
// If the picture cannot be read, the plain paper or night color shows.
import UIKit

final class GodotCoverView {
    /// The one view on the window.
    let view: UIView
    private let shownAt = Date()

    private static let night = UIColor(red: 0.05, green: 0.08, blue: 0.16, alpha: 1)
    private static let panelColor = UIColor(red: 0.04, green: 0.07, blue: 0.16, alpha: 0.85)

    // The game's PAPER and INK (newgame/scripts/style.gd).
    private static let paper = UIColor(red: 255 / 255, green: 246 / 255, blue: 228 / 255, alpha: 1)
    private static let ink = UIColor(red: 36 / 255, green: 28 / 255, blue: 58 / 255, alpha: 1)

    /// Builds the cover on the foreground-active scene's key window: the old map's with its words, or the new game's
    /// when there are none. Nil when there is no such window.
    init?(words: String?) {
        guard let window = GodotCoverView.foregroundKeyWindow() else { return nil }

        let root = UIView(frame: window.bounds)
        root.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        root.isUserInteractionEnabled = true  // takes the touches: nothing behind it is reachable
        root.accessibilityViewIsModal = true
        if let words = words {
            let isPad = window.traitCollection.userInterfaceIdiom == .pad
            GodotCoverView.addMap(to: root, words: words, fontSize: isPad ? 40 : 28)
        } else {
            GodotCoverView.addFaces(to: root)
        }

        window.addSubview(root)
        window.bringSubviewToFront(root)
        root.layoutIfNeeded()
        self.view = root
    }

    // The loading page lays its faces out by the safe height, in the middle of the safe width (loading_screen.gd). The
    // picture is that page as a square, so over the safe height its faces fall on the page's, on either landscape side.
    private static func addFaces(to root: UIView) {
        root.backgroundColor = paper
        // In the app's own assets; newgame/tools/make_splash.gd draws it.
        let picture = UIImageView(image: UIImage(named: "LoadingFaces"))
        picture.translatesAutoresizingMaskIntoConstraints = false
        picture.contentMode = .scaleToFill
        root.addSubview(picture)

        let wheel = UIActivityIndicatorView(style: .large)
        wheel.translatesAutoresizingMaskIntoConstraints = false
        wheel.color = ink
        wheel.startAnimating()
        picture.addSubview(wheel)

        let safe = root.safeAreaLayoutGuide
        // Upright (an iPad only), the page is laid out in a landscape band in the middle (safe_area.gd).
        if root.bounds.height > root.bounds.width {
            NSLayoutConstraint.activate([
                picture.heightAnchor.constraint(equalTo: safe.widthAnchor, multiplier: 0.625),
                picture.centerYAnchor.constraint(equalTo: safe.centerYAnchor),
            ])
        } else {
            NSLayoutConstraint.activate([
                picture.topAnchor.constraint(equalTo: safe.topAnchor),
                picture.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
            ])
        }
        NSLayoutConstraint.activate([
            picture.widthAnchor.constraint(equalTo: picture.heightAnchor),
            picture.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            wheel.centerXAnchor.constraint(equalTo: picture.centerXAnchor),
            // Where the page's bar comes later: its middle is at 0.635 of the height, 1.27 times the picture's middle.
            NSLayoutConstraint(item: wheel, attribute: .centerY, relatedBy: .equal,
                               toItem: picture, attribute: .centerY, multiplier: 1.27, constant: 0),
        ])
    }

    private static func addMap(to root: UIView, words: String, fontSize: CGFloat) {
        root.backgroundColor = night
        if let image = GodotCoverView.loadPicture() {
            let picture = UIImageView(image: image)
            picture.frame = root.bounds
            picture.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            picture.contentMode = .scaleAspectFill
            picture.clipsToBounds = true
            root.addSubview(picture)
        }

        let panel = UIView()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = GodotCoverView.panelColor
        panel.layer.cornerRadius = 24
        // One accessibility element for the whole panel: it reads the words.
        panel.isAccessibilityElement = true
        panel.accessibilityLabel = words
        panel.accessibilityTraits = .staticText

        let label = UILabel()
        label.text = words
        label.font = GodotCoverView.roundedBold(size: fontSize)
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 2
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7

        let spinner = UIActivityIndicatorView(style: .large)
        spinner.color = .white
        spinner.startAnimating()

        let stack = UIStackView(arrangedSubviews: [label, spinner])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 14

        panel.addSubview(stack)
        root.addSubview(panel)

        let safe = root.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            // The panel hugs its content and sits centered; it never runs edge to edge.
            panel.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            panel.leadingAnchor.constraint(greaterThanOrEqualTo: safe.leadingAnchor, constant: 24),
            panel.trailingAnchor.constraint(lessThanOrEqualTo: safe.trailingAnchor, constant: -24),
            panel.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -32),
            stack.topAnchor.constraint(equalTo: panel.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -32),
            label.widthAnchor.constraint(lessThanOrEqualTo: stack.widthAnchor),
        ])
    }

    /// The size the cover was laid out at, in points.
    var size: CGSize { view.bounds.size }

    /// How long the cover has been up, in whole milliseconds.
    func millisecondsUp() -> Int {
        return Int(Date().timeIntervalSince(shownAt) * 1000)
    }

    /// Takes the cover off the window at once.
    func remove() {
        view.removeFromSuperview()
    }

    // The key window of the foreground-active window scene (the same rule the shim uses to find where to show Godot).
    private static func foregroundKeyWindow() -> UIWindow? {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene,
                  windowScene.activationState == .foregroundActive
            else { continue }
            for window in windowScene.windows where window.isKeyWindow {
                return window
            }
        }
        return nil
    }

    private static func roundedBold(size: CGFloat) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: .bold)
        if let design = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: design, size: size)
        }
        return base
    }

    // The picture ships as a package resource. `.copy` keeps its folder, so the code tries the Resources folder first,
    // then the top level.
    private static func loadPicture() -> UIImage? {
        let bundle = Bundle.module
        let url = bundle.url(forResource: "LoadingMap", withExtension: "jpg", subdirectory: "Resources")
            ?? bundle.url(forResource: "LoadingMap", withExtension: "jpg")
        guard let found = url, let data = try? Data(contentsOf: found) else { return nil }
        return UIImage(data: data)
    }
}
