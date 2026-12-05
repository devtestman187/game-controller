import 'dart:async';

import '../city/stop_controller.dart';

/// The ms in a second.
const _secondMs = Duration.millisecondsPerSecond;

/// Keeps the "Building in" number on the hold's own second boundaries, and tells when a new number is shown.
///
/// The stop panel owns one and calls [sync] from its build. While a hold counts, [sync] sets ONE timer to the next
/// whole second of the hold's time left, so the number flips exactly then whatever the phase of the panel's own 1 s
/// ticker. A change of the stop (a hold starting or dropping, a pause) rebuilds the panel, which calls [sync] again, so
/// the timer follows. No hold, or a paused one, has no timer.
final class StopHoldTicker {
  /// Creates a ticker that calls [onFlip] when the hold crosses a second (the panel rebuilds) and [onNumber] once for
  /// each number shown: 5 at the start, again after a restart, never while paused.
  StopHoldTicker({required this.onFlip, required this.onNumber});

  /// Called when the hold crosses a second boundary.
  final void Function() onFlip;

  /// Called with the number now shown, once per distinct number and again after a restart to 5.
  final void Function(int number) onNumber;

  Timer? _timer;
  int? _number;
  int? _leftMs;

  /// Re-reads the hold of [stop]: returns the whole seconds left on it (the number to show), or null when no hold
  /// runs, and sets or clears the timer for the next boundary.
  int? sync(StopController stop) {
    _timer?.cancel();
    _timer = null;
    final leftMs = stop.holdLeftMs;
    if (leftMs == null) {
      _number = null;
      _leftMs = null;
      return null;
    }
    final number = (leftMs + _secondMs - 1) ~/ _secondMs;
    if (stop.round?.isPaused ?? false) return number;
    final before = _leftMs;
    _leftMs = leftMs;
    // More time left than a moment ago means the hold started over.
    if (number != _number || (before != null && leftMs > before)) {
      _number = number;
      onNumber(number);
    }
    final phase = leftMs % _secondMs;
    _timer = Timer(Duration(milliseconds: (phase == 0 ? _secondMs : phase) + 1), onFlip);
    return number;
  }

  /// Cancels the timer; the panel calls it when it goes.
  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
