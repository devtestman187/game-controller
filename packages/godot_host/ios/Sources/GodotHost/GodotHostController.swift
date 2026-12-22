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
    // How the game asks for a rate and hears what was set, through the process environment. The same two names are in
    // newgame/scripts/pacer.gd.
    private let wishName = "THUMB_GAME_RATE_WISH"
    private let appliedName = "THUMB_GAME_RATE_APPLIED"

    // The rate last given to the view, nil before the first.
    private var appliedRate: Int32?
    private var rateTimer: Timer?
    private var started = false
    private var failureCode: Int32?
    private var hidden = false
    private var armed = false
    private var ticker: ArmTicker?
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

    /// Handles one channel call and answers through `reply`. `cover` answers on the next turn of the main run loop, so
    /// the cover is on screen before the caller starts the engine; every other call answers at once. MUST be called on
    /// the main thread.
    public func handle(method: String, arguments: Any?, reply: @escaping (GodotHostResult) -> Void) {
        switch method {
        case GodotHostNames.cover:
            showCover(arguments, reply: reply)
        case GodotHostNames.uncover:
            reply(hideCover())
        default:
            reply(handle(method: method, arguments: arguments))
        }
    }

    private func showCover(_ arguments: Any?, reply: @escaping (GodotHostResult) -> Void) {
        let map = arguments as? [String: Any]
        openRunLog(map?[GodotHostNames.record] as? String)
        if cover != nil {
            // A second cover while one is up changes nothing.
        } else if let made = GodotCoverView(words: (map?[GodotHostNames.words] as? String) ?? "") {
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
        DispatchQueue.main.async {
            reply(.ok("ok"))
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
            "--audio-driver", "Dummy",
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
        if started && !hidden && !inBackground {
            runLog?.startTimer()
            startRatePoll()
        } else {
            runLog?.stopTimer()
            stopRatePoll()
        }
    }

    // The game's wish: "60", and anything else (or none yet) is the view's own rate.
    private func wishedRate() -> Int32 {
        guard let value = getenv(wishName) else { return fullRate }
        return String(cString: value) == "60" ? 60 : fullRate
    }

    // The one place that sets the display link's rate: hidden wins, else the game's wish. The engine can restart its
    // link at another rate on a show or a scene event, so those set it even when it is unchanged; the poll does not.
    private func setRate(onlyIfChanged: Bool) {
        let rate = hidden ? hiddenRate : wishedRate()
        if onlyIfChanged && rate == appliedRate { return }
        appliedRate = rate
        godot_shim_set_frame_rate(rate)
        setenv(appliedName, "\(rate)", 1)
    }

    // The game cannot call us, so its wish is read about twice a second. A timer of the main run loop fires between
    // frames, never inside one.
    private func startRatePoll() {
        if rateTimer != nil { return }
        let timer = Timer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.setRate(onlyIfChanged: true)
        }
        RunLoop.main.add(timer, forMode: .common)
        rateTimer = timer
    }

    private func stopRatePoll() {
        rateTimer?.invalidate()
        rateTimer = nil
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
        setRate(onlyIfChanged: false)
        runLog?.line("shown", note: "side \(godot_shim_screen_side())")
        updateTimer()
    }

    /// The view sits in the window below the app's own view, drawing at the game's rate: the app still shows, and Godot
    /// draws its first frame unseen. `front` (showFull) brings it over the app once Godot has said it drew.
    private func parkFull() {
        hidden = false
        godot_shim_park()
        setRate(onlyIfChanged: false)
        runLog?.line("parked", note: "side \(godot_shim_screen_side())")
        updateTimer()
    }

    private func hideSlow() {
        hidden = true
        godot_shim_hide()
        setRate(onlyIfChanged: false)
        runLog?.line("hidden", note: "side \(godot_shim_screen_side())")
        updateTimer()
    }

    // Arming is the design note's rule: scene events reach the engine only after it has started with result 0 and a
    // display link of our own has ticked twice (the engine's first tick runs its setup on the main thread without a
    // break, so any later callback runs after it). Events before that are dropped.
    private func arm() {
        let ticker = ArmTicker { [weak self] in
            guard let self = self else { return }
            self.armed = true
            self.runLog?.line("firstFrame", note: "side \(godot_shim_screen_side())")
            self.observeScenes()
            // The app was already active when the engine started, so its first "focus in" never came: send it once.
            if UIApplication.shared.applicationState == .active { _ = godot_shim_scene_event(0) }
            // The engine's focus-in restarts full speed: set the rate again.
            self.setRate(onlyIfChanged: false)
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
                // The engine's own focus-in restarts the display link at full rate: set the rate again.
                self.setRate(onlyIfChanged: false)
            }
            observers.append(observer)
        }
    }
}
