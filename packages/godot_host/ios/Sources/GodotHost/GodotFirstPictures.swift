// Not compiled yet: no test on a PC runs it, so the next iPhone build and a device check prove it.

/// Knows when the engine has drawn its first pictures, and tells the one who waits for them. The engine says nothing
/// about it, so they are counted in ticks of the display. Every method runs on the main thread.
final class GodotFirstPictures {
    // The engine's first tick sets it up and the next ones draw. This many more of ours are at least six of its pictures
    // (it may draw at 60 a second while our link ticks at 120): the game's loading page stands by then.
    private static let ticks = 12

    private var drawn = false
    private var waiting: (() -> Void)?

    /// Calls `then` once they are drawn: at once, or later.
    func whenDrawn(_ then: @escaping () -> Void) {
        if drawn {
            then()
        } else {
            waiting = then
        }
    }

    /// The engine is set up: from now on it draws. Called once.
    func engineIsSetUp() {
        let counter = TickCounter(GodotFirstPictures.ticks) { [weak self] in
            guard let self = self else { return }
            self.drawn = true
            self.waiting?()
            self.waiting = nil
        }
        counter.start()
    }
}
