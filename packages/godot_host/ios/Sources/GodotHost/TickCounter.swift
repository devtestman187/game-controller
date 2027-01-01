// Not compiled yet: no test on a PC runs it, so the next iPhone build and a device check prove it.
import UIKit

/// A display link target of our own: counts its ticks, then calls back once and stops. The link holds it until then.
final class TickCounter: NSObject {
    private var left: Int
    private let onDone: () -> Void

    init(_ ticks: Int, onDone: @escaping () -> Void) {
        self.left = ticks
        self.onDone = onDone
    }

    func start() {
        let link = CADisplayLink(target: self, selector: #selector(TickCounter.tick(_:)))
        link.add(to: .main, forMode: .common)
    }

    @objc func tick(_ link: CADisplayLink) {
        left -= 1
        if left <= 0 {
            link.invalidate()
            onDone()
        }
    }
}
