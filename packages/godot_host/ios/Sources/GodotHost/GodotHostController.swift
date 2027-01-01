// Built and run on an iPhone. No test on a PC runs it, so a change needs a device check.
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
    public static let park = "park"
    public static let finish = "finish"
    public static let port = "port"
    public static let token = "token"
    public static let look = "look"
    public static let record = "record"
    public static let test = "test"
    // The loading cover (answers in handle(method:arguments:reply:)): cover takes `words` and `record`.
    public static let cover = "cover"
    public static let uncover = "uncover"
    public static let words = "words"
    // The new game, opened by the app's first page (new_game.dart): whether this run is for the old game, the cover
    // with the faces, the start, and the answer that comes once the engine has drawn.
    public static let opensOld = "opensOld"
    public static let faces = "faces"
    public static let open = "open"
    public static let drawn = "drawn"
}

public enum GodotHostResult {
    case ok(String)
    case error(code: String, message: String)
    case notImplemented
}

/// The one controller of the Godot view. Every method runs on the main thread.
public final class GodotHostController {
    public static let shared = GodotHostController()

    /// Set by the app before its first page asks: the app was opened with "Old game" at its icon.
    public var oldGameAsked = false

    // Sets the display link's rate, and holds whether the view is hidden.
    private let pacer = GodotRatePacer()
    private var started = false
    private var failureCode: Int32?
    private var armed = false
    private let pictures = GodotFirstPictures()
    private var observers: [NSObjectProtocol] = []
    // The native record: nil when the launch call named no record folder (then nothing is logged).
    private var runLog: GodotRunLog?
    private var logObserved = false
    private var inBackground = false
    // The loading cover while it is up (on the window, over everything), else nil.
    private var cover: GodotCoverView?
    // The strdup copies of the engine arguments live for the whole app run. The engine copies them, but we keep them
    // anyway so no pointer it might hold ever dangles.
    private var keptArgv: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?

    private init() {
        observeBackground()
    }

    /// Handles one channel call. MUST be called on the main thread.
    public func handle(method: String, arguments: Any?) -> GodotHostResult {
        switch method {
        case GodotHostNames.launch:
            return launch(arguments)
        case GodotHostNames.open:
            return launch(arguments, newGame: true)
        case GodotHostNames.opensOld:
            // Only an iPhone opens the new game.
            return .ok(oldGameAsked || UIDevice.current.userInterfaceIdiom != .phone ? "yes" : "no")
        case GodotHostNames.front:
            if started { showFull() }
            return .ok("ok")
        case GodotHostNames.park:
            if started { parkFull() }
            return .ok("ok")
        case GodotHostNames.back, GodotHostNames.finish:
            // Finish is the same as back: the engine never quits and is never torn down.
            if started { hideSlow() }
            return .ok("ok")
        default:
            return .notImplemented
        }
    }

    /// Handles one channel call and answers through `reply`. `cover` and `faces` answer on the next turn of the main run
    /// loop, so the cover is on screen before the caller starts the engine; `drawn` answers once the engine has drawn;
    /// every other call answers at once. MUST be called on the main thread.
    public func handle(method: String, arguments: Any?, reply: @escaping (GodotHostResult) -> Void) {
        switch method {
        case GodotHostNames.cover:
            showCover(arguments, faces: false, reply: reply)
        case GodotHostNames.faces:
            showCover(arguments, faces: true, reply: reply)
        case GodotHostNames.drawn:
            if started {
                pictures.whenDrawn { reply(.ok("ok")) }
            } else {
                reply(.error(code: "not_started", message: "the engine does not run"))
            }
        case GodotHostNames.uncover:
            reply(hideCover())
        default:
            reply(handle(method: method, arguments: arguments))
        }
    }

    private func showCover(_ arguments: Any?, faces: Bool, reply: @escaping (GodotHostResult) -> Void) {
        let map = arguments as? [String: Any]
        let words: String? = faces ? nil : ((map?[GodotHostNames.words] as? String) ?? "")
        openRunLog(map?[GodotHostNames.record] as? String)
        if cover != nil {
            // A second cover while one is up changes nothing.
        } else if let made = GodotCoverView(words: words) {
            cover = made
            made.view.layoutIfNeeded()
            CATransaction.flush()
            let width = Int(made.size.width)
            let height = Int(made.size.height)
            runLog?.line("cover", note: "up size \(width)x\(height) side \(godot_shim_screen_side())")
        } else {
            runLog?.line("cover", note: "no window")
        }
        // The answer comes on the next turn of the main run loop: the cover is drawn before the engine blocks the thread.
        let answer = cover == nil ? "no window" : "ok"
        DispatchQueue.main.async {
            reply(.ok(answer))
        }
    }

    private func hideCover() -> GodotHostResult {
        if cover == nil { return .ok("ok") }
        let milliseconds = cover?.millisecondsUp() ?? 0
        cover?.remove()
        cover = nil
        runLog?.line("cover", note: "down after \(milliseconds) ms")
        return .ok("ok")
    }

    // Opens the run log when the call names a folder and it is not open yet. Safe to call again: a log that is open stays
    // as it is (never opened or rotated a second time).
    private func openRunLog(_ folder: String?) {
        if runLog == nil {
            if let folder = folder, !folder.isEmpty {
                runLog = GodotRunLog(folder: folder)
                if let log = runLog {
                    godot_shim_set_log_fd(log.descriptor)
                    observeLog()
                }
            }
        }
    }

    private func launch(_ arguments: Any?, newGame: Bool = false) -> GodotHostResult {
        let map = arguments as? [String: Any]
        // The new game is only told that it runs inside an app, where it must never quit. The old map gets its feed.
        var hostFlags = ["--embedded"]
        if !newGame {
            guard let port = map?[GodotHostNames.port] as? Int,
                  let secret = map?[GodotHostNames.token] as? String, !secret.isEmpty
            else {
                return .error(code: "bad_args", message: "launch needs port and token")
            }
            hostFlags = ["--feed-port=\(port)", "--feed-token=\(secret)"]
        }
        guard let mapFile = mapFilePath(), FileManager.default.fileExists(atPath: mapFile) else {
            return .error(code: "no_map", message: "the map file is missing")
        }
        if failureCode != nil {
            return .error(code: "engine_failed", message: "the engine failed earlier in this run")
        }

        let testKind = map?[GodotHostNames.test] as? String
        openRunLog(map?[GodotHostNames.record] as? String)
        if testKind == "noready" {
            // The engine is not started (or, when it already runs, not shown): the Dart side sees a quiet answer.
            runLog?.line("problem", note: "test noready")
            if started { hideSlow() }
            return .ok("ok")
        }

        if started {
            parkFull()
            if let kind = testKind { armTest(kind) }
            return .ok("ok")
        }

        var args: [String] = [
            Bundle.main.executablePath ?? "",
            "--rendering-method", "mobile",
            "--rendering-driver", "metal",
        ]
        if let folder = map?[GodotHostNames.record] as? String, !folder.isEmpty {
            args.append("--log-file")
            args.append((folder as NSString).appendingPathComponent("godot.log"))
        }
        args.append("--")
        // This host sets the display link's rate itself: the game asks, and leaves the engine's own cap off.
        args.append("--host-paces")
        if let look = map?[GodotHostNames.look] as? [String] {
            args.append(contentsOf: look.filter { $0.hasPrefix("--") })
        }
        args.append(contentsOf: hostFlags)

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

        runLog?.line("launch", note: "side \(godot_shim_screen_side())")
        let code = godot_shim_start(Int32(count), keptArgv)
        if code == -2 {
            // No window yet: not a failure of the engine, so a later launch retries.
            return .error(code: "no_window", message: "no window to show the map in yet")
        }
        if code != 0 {
            failureCode = code
            runLog?.line("problem", note: "start code \(code)")
            return .error(code: "engine_failed", message: "the engine did not start (code \(code))")
        }
        runLog?.line("view", note: "turn guard \(godot_shim_turn_guard()) side \(godot_shim_screen_side())")
        started = true
        parkFull()
        arm()
        if let kind = testKind { armTest(kind) }
        return .ok("ok")
    }

    /// The test kinds (only when the launch call named one): five seconds after the view is shown, write the line, then
    /// make the fault. An unknown kind does nothing. `noready` is handled in `launch`.
    private func armTest(_ kind: String) {
        let fault: Int32
        switch kind {
        case "crash": fault = 0
        case "exit": fault = 1
        case "hang": fault = 2
        default: return
        }
        // The controller is a singleton that lives for the whole run, so the closure holds it strongly.
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            self.runLog?.line("problem", note: "test \(kind)")
            godot_shim_test_fault(fault)
        }
    }

    // The app-level lines: memory warnings, thermal changes, background and foreground. Added once, with the log.
    private func observeLog() {
        if logObserved { return }
        logObserved = true
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.runLog?.line("memory", note: "warning")
        })
        observers.append(center.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.runLog?.line("heat")
        })
        observers.append(center.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.runLog?.line("background")
        })
        observers.append(center.addObserver(
            forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.runLog?.line("foreground")
        })
    }

    // Added once, with the controller: the timers stop in the background whether or not the run has a record.
    private func observeBackground() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            self.inBackground = true
            self.updateTimer()
        })
        observers.append(center.addObserver(
            forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            self.inBackground = false
            self.updateTimer()
        })
    }

    // The 10 second memory line and the rate poll: on while the view is shown and the app is in front.
    private func updateTimer() {
        if started && !pacer.hidden && !inBackground {
            runLog?.startTimer()
            pacer.startRatePoll()
        } else {
            runLog?.stopTimer()
            pacer.stopRatePoll()
        }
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
        pacer.hidden = false
        godot_shim_show()
        pacer.setRate(onlyIfChanged: false)
        runLog?.line("shown", note: "side \(godot_shim_screen_side())")
        updateTimer()
    }

    /// The view sits in the window below the app's own view, drawing at the game's rate: the app still shows, and Godot
    /// draws its first frame unseen. `front` (showFull) brings it over the app once Godot has said it drew.
    private func parkFull() {
        pacer.hidden = false
        godot_shim_park()
        pacer.setRate(onlyIfChanged: false)
        runLog?.line("parked", note: "side \(godot_shim_screen_side())")
        updateTimer()
    }

    private func hideSlow() {
        pacer.hidden = true
        godot_shim_hide()
        pacer.setRate(onlyIfChanged: false)
        runLog?.line("hidden", note: "side \(godot_shim_screen_side())")
        updateTimer()
    }

    // Arming is the design note's rule: scene events reach the engine only after it has started with result 0 and a
    // display link of our own has ticked twice (the engine's first tick runs its setup on the main thread without a
    // break, so any later callback runs after it). Events before that are dropped.
    private func arm() {
        let ticker = TickCounter(2) { [weak self] in
            guard let self = self else { return }
            self.armed = true
            self.runLog?.line("firstFrame", note: "side \(godot_shim_screen_side())")
            self.observeScenes()
            // The app was already active when the engine started, so its first "focus in" never came: send it once.
            if UIApplication.shared.applicationState == .active { _ = godot_shim_scene_event(0) }
            // The engine's focus-in restarts full speed: set the rate again.
            self.pacer.setRate(onlyIfChanged: false)
            self.pictures.engineIsSetUp()
        }
        ticker.start()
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
                // The engine's own focus-in restarts the display link at full rate: set the rate again.
                self.pacer.setRate(onlyIfChanged: false)
            }
            observers.append(observer)
        }
    }
}
