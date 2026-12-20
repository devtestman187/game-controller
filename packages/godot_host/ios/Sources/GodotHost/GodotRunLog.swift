// NOT COMPILED: written on a PC with no Swift or Xcode. Check it with a real iOS build before relying on it.
//
// The native run record: one text file, one line per step, each line written and synced at once so a crash or a kill
// keeps everything up to the last line. Format (the Dart side reads it): `<ISO time UTC, Z> <step> mem=<MB> free=<MB>
// heat=<0-3> <note>`. Every error is swallowed: a log that cannot be written never changes what the app does.
import Foundation
import GodotHostShim

final class GodotRunLog {
    /// The open descriptor of native.log (kept open for the whole run; the shim's exit hook writes to it too).
    let descriptor: Int32

    // Every write runs on this one serial queue, so the lines keep their order.
    private let queue = DispatchQueue(label: "thumbparty.godot.runlog")
    private let formatter: ISO8601DateFormatter
    // Only touched from the main thread.
    private var timer: DispatchSourceTimer?

    /// Opens `<folder>/native.log` (create, append). Nil when the folder is empty or the file cannot be opened.
    init?(folder: String) {
        if folder.isEmpty { return nil }
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let path = (folder as NSString).appendingPathComponent("native.log")
        let opened = Darwin.open(path, O_WRONLY | O_CREAT | O_APPEND, 0o644)
        if opened < 0 { return nil }
        let format = ISO8601DateFormatter()
        format.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        self.formatter = format
        self.descriptor = opened
    }

    /// Writes one line and returns when it is on disk.
    func line(_ step: String, note: String? = nil) {
        queue.sync {
            self.append(step, note)
        }
    }

    /// Starts the line every 10 seconds (the step `memory`). Does nothing when it already runs.
    func startTimer() {
        if timer != nil { return }
        let source = DispatchSource.makeTimerSource(queue: queue)
        source.schedule(deadline: .now() + 10, repeating: .seconds(10))
        source.setEventHandler { [weak self] in
            self?.append("memory", nil)
        }
        timer = source
        source.resume()
    }

    func stopTimer() {
        timer?.cancel()
        timer = nil
    }

    // One write and one fsync. Runs only on the queue.
    private func append(_ step: String, _ note: String?) {
        var text = "\(formatter.string(from: Date())) \(step)"
        text += " mem=\(godot_shim_footprint_mb()) free=\(godot_shim_free_mb())"
        text += " heat=\(ProcessInfo.processInfo.thermalState.rawValue)"
        if let note = note, !note.isEmpty {
            text += " " + note.replacingOccurrences(of: "\n", with: " ")
        }
        text += "\n"
        let bytes = Array(text.utf8)
        bytes.withUnsafeBufferPointer { buffer in
            if let base = buffer.baseAddress {
                _ = Darwin.write(descriptor, base, buffer.count)
            }
        }
        _ = fsync(descriptor)
    }
}
