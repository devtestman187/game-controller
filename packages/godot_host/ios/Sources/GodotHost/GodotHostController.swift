// NOT COMPILED: written on a PC with no Swift or Xcode. Check it with a real iOS build before relying on it.
//
// The logic of the Godot map home on iOS. It never imports Flutter: a few lines of glue in the app (which does import
// Flutter) make the method channel and call `GodotHostController.handle`. Answers match the Android side
// (GodotHostWiring.kt).
import Foundation
import UIKit
import GodotHostShim

public let godotHostChannelName = "thumbparty/godot_host"

/// The call names and argument keys, the same strings the Dart and Kotlin sides use.
public enum GodotHostNames {
    public static let launch = "launch"
    public static let front = "front"
    public static let back = "back"
    public static let finish = "finish"
    public static let port = "port"
    public static let token = "token"
    public static let look = "look"
}

public enum GodotHostResult {
    case ok(String)
    case error(code: String, message: String)
    case notImplemented
}

/// A display link target of our own: counts two ticks, then calls back once and stops.
private final class ArmTicker: NSObject {
    private var ticks = 0
    private let onArmed: () -> Void

    init(onArmed: @escaping () -> Void) {
        self.onArmed = onArmed
    }

    @objc func tick(_ link: CADisplayLink) {
        ticks += 1
        if ticks >= 2 {
            link.invalidate()
            onArmed()
        }
    }
}

/// The one controller of the Godot view. Every method runs on the main thread.
public final class GodotHostController {
    public static let shared = GodotHostController()

    /// Frames per second while the view is hidden (the engine's connection retry still needs a slow tick).
    private let hiddenRate: Int32 = 4
    private let fullRate: Int32 = 0  // 0 = the view's own rate

    private var started = false
    private var failureCode: Int32?
    private var hidden = false
    private var armed = false
    private var ticker: ArmTicker?
    private var observers: [NSObjectProtocol] = []
    // The strdup copies of the engine arguments live for the whole app run. The engine copies them, but we keep them
    // anyway so no pointer it might hold ever dangles.
    private var keptArgv: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?

    private init() {}

    /// Handles one channel call. MUST be called on the main thread.
    public func handle(method: String, arguments: Any?) -> GodotHostResult {
        switch method {
        case GodotHostNames.launch:
            return launch(arguments)
        case GodotHostNames.front:
            if started { showFull() }
            return .ok("ok")
        case GodotHostNames.back, GodotHostNames.finish:
            // Finish is the same as back: the engine never quits and is never torn down.
            if started { hideSlow() }
            return .ok("ok")
        default:
            return .notImplemented
        }
    }

    private func launch(_ arguments: Any?) -> GodotHostResult {
        let map = arguments as? [String: Any]
        guard let port = map?[GodotHostNames.port] as? Int,
              let secret = map?[GodotHostNames.token] as? String, !secret.isEmpty
        else {
            return .error(code: "bad_args", message: "launch needs port and token")
        }
        guard let mapFile = mapFilePath(), FileManager.default.fileExists(atPath: mapFile) else {
            return .error(code: "no_map", message: "the map file is missing")
        }
        if failureCode != nil {
            return .error(code: "engine_failed", message: "the engine failed earlier in this run")
        }
        if started {
            showFull()
            return .ok("ok")
        }

        var args: [String] = [
            Bundle.main.executablePath ?? "",
            "--rendering-method", "mobile",
            "--rendering-driver", "metal",
            "--audio-driver", "Dummy",
            "--",
        ]
        if let look = map?[GodotHostNames.look] as? [String] {
            args.append(contentsOf: look.filter { $0.hasPrefix("--") })
        }
        args.append("--feed-port=\(port)")
        args.append("--feed-token=\(secret)")

        // Built once: a retry after "no window" reuses the same argv (the engine copies it on its first start).
        let count = args.count
        if keptArgv == nil {
            let argv = UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>.allocate(capacity: count + 1)
            for (index, arg) in args.enumerated() {
                argv[index] = strdup(arg)
            }
            argv[count] = nil
            keptArgv = argv  // never freed
        }

        let code = godot_shim_start(Int32(count), keptArgv)
        if code == -2 {
            // No window yet: not a failure of the engine, so a later launch retries.
            return .error(code: "no_window", message: "no window to show the map in yet")
        }
        if code != 0 {
            failureCode = code
            return .error(code: "engine_failed", message: "the engine did not start (code \(code))")
        }
        started = true
        showFull()
        arm()
        return .ok("ok")
    }

    /// The map file: `<executable name>.pck` in the bundle root, or in the folder named by the Info.plist key
    /// `godot_path` (a relative value is joined with the bundle path).
    private func mapFilePath() -> String? {
        guard let exe = Bundle.main.executablePath else { return nil }
        let name = (exe as NSString).lastPathComponent + ".pck"
        var folder = Bundle.main.bundlePath
        if let custom = Bundle.main.object(forInfoDictionaryKey: "godot_path") as? String, !custom.isEmpty {
            folder = custom.hasPrefix("/") ? custom : (folder as NSString).appendingPathComponent(custom)
        }
        return (folder as NSString).appendingPathComponent(name)
    }

    private func showFull() {
        hidden = false
        godot_shim_show()
        godot_shim_set_frame_rate(fullRate)
    }

    private func hideSlow() {
        hidden = true
        godot_shim_hide()
        godot_shim_set_frame_rate(hiddenRate)
    }

    // Arming is the design note's rule: scene events reach the engine only after it has started with result 0 and a
    // display link of our own has ticked twice (the engine's first tick runs its setup on the main thread without a
    // break, so any later callback runs after it). Events before that are dropped.
    private func arm() {
        let ticker = ArmTicker { [weak self] in
            guard let self = self else { return }
            self.armed = true
            self.observeScenes()
            // The app was already active when the engine started, so its first "focus in" never came: send it once.
            if UIApplication.shared.applicationState == .active { _ = godot_shim_scene_event(0) }
            // The engine's focus-in restarts full speed: a hidden Godot goes back to the slow rate.
            if self.hidden { godot_shim_set_frame_rate(self.hiddenRate) }
        }
        self.ticker = ticker
        let link = CADisplayLink(target: ticker, selector: #selector(ArmTicker.tick(_:)))
        link.add(to: .main, forMode: .common)
    }

    private func observeScenes() {
        let events: [(Notification.Name, Int32)] = [
            (UIScene.didActivateNotification, 0),
            (UIScene.willDeactivateNotification, 1),
            (UIScene.willEnterForegroundNotification, 2),
            (UIScene.didEnterBackgroundNotification, 3),
        ]
        for (name, kind) in events {
            let observer = NotificationCenter.default.addObserver(
                forName: name, object: nil, queue: .main
            ) { [weak self] _ in
                guard let self = self, self.armed else { return }
                _ = godot_shim_scene_event(kind)
                // The engine's own focus-in restarts the display link at full rate: set the slow rate again.
                if self.hidden { godot_shim_set_frame_rate(self.hiddenRate) }
            }
            observers.append(observer)
        }
    }
}
