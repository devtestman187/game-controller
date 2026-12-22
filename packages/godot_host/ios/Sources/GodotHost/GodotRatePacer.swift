// NOT COMPILED: written on a PC with no Swift or Xcode. Check it with a real iOS build before relying on it.
//
// The display link's rate for the Godot view: the game asks through the process environment, this sets the rate and
// writes back what it set. The controller owns the one instance. Every method runs on the main thread.
import Foundation
import GodotHostShim

final class GodotRatePacer {
    /// Frames per second while the view is hidden (the engine's connection retry still needs a slow tick).
    private let hiddenRate: Int32 = 4
    private let fullRate: Int32 = 0  // 0 = the view's own rate
    // The same two names are in newgame/scripts/pacer.gd.
    private let wishName = "THUMB_GAME_RATE_WISH"
    private let appliedName = "THUMB_GAME_RATE_APPLIED"

    /// Set by the controller before it sets the rate.
    var hidden = false

    // The rate last given to the view, nil before the first.
    private var appliedRate: Int32?
    private var rateTimer: Timer?

    // The game's wish: "60", and anything else (or none yet) is the view's own rate.
    private func wishedRate() -> Int32 {
        guard let value = getenv(wishName) else { return fullRate }
        return String(cString: value) == "60" ? 60 : fullRate
    }

    // The one place that sets the display link's rate: hidden wins, else the game's wish. The engine can restart its
    // link at another rate on a show or a scene event, so those set it even when it is unchanged; the poll does not.
    func setRate(onlyIfChanged: Bool) {
        let rate = hidden ? hiddenRate : wishedRate()
        if onlyIfChanged && rate == appliedRate { return }
        appliedRate = rate
        godot_shim_set_frame_rate(rate)
        setenv(appliedName, "\(rate)", 1)
    }

    // The game cannot call us, so its wish is read about twice a second. The engine's drawView drains the main run loop
    // at the start of a frame, so the timer can fire there, before anything is drawn: the display link may then be
    // replaced at that point, only when the wish changed.
    func startRatePoll() {
        if rateTimer != nil { return }
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.setRate(onlyIfChanged: true)
        }
        RunLoop.main.add(timer, forMode: .common)
        rateTimer = timer
    }

    func stopRatePoll() {
        rateTimer?.invalidate()
        rateTimer = nil
    }
}
