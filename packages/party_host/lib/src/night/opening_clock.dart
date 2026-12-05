import 'dart:async';

import 'package:flutter/foundation.dart';

import 'night_flow_controller.dart' show NightSchedule;
import 'opening_plan.dart';

/// How often the clock moves on, in milliseconds. The elapsed time is counted in these steps, so it is the same on
/// real time and on a fake [NightSchedule].
const openingTickMs = 100;

/// The opening's beat timer. It starts when built, moves through the plan's beats, and calls [onDone] once: when the
/// last beat ends (`ranToEnd` true) or at [skip] (false). The seen flag needs that difference.
///
/// It freezes while [away] says the host app is hidden and resumes from the frozen point when shown, however long
/// that took: an opening is not a round, so a long absence ends nothing. Its timers run on [schedule], the same
/// injectable scheduler the night flow uses, so a test runs it on fake time. [dispose] cancels everything.
class OpeningClock extends ChangeNotifier {
  OpeningClock({required this.plan, required this._away, required this.onDone, NightSchedule? schedule})
    : _schedule = schedule ?? _realTimer {
    _away.addListener(_onAway);
    _arm();
  }

  static Timer _realTimer(Duration after, void Function() fire) => Timer(after, fire);

  /// What the clock times.
  final OpeningPlan plan;

  /// Called once when the opening ends; `ranToEnd` is true only when it played to its end, not when skipped.
  final void Function({required bool ranToEnd}) onDone;

  final ValueListenable<bool> _away;
  final NightSchedule _schedule;
  Timer? _timer;
  int _elapsedMs = 0;
  bool _done = false;
  bool _ranToEnd = false;
  bool _disposed = false;

  /// The whole opening's length in milliseconds.
  int get totalMs => plan.totalSeconds * 1000;

  /// How much of the opening has played, in milliseconds; it does not move while the host is away.
  int get elapsedMs => _elapsedMs;

  /// The index of the beat showing, in [OpeningPlan.beats]; the last one once the opening is done.
  int get beat {
    var end = 0;
    for (var index = 0; index < plan.beats.length; index++) {
      end += plan.beats[index].seconds * 1000;
      if (_elapsedMs < end) return index;
    }
    return plan.beats.length - 1;
  }

  /// Whether the opening has ended, by its end or by [skip].
  bool get isDone => _done;

  /// Whether the opening played to its end: true only after a natural finish, false after [skip] or before done.
  bool get ranToEnd => _ranToEnd;

  /// Ends the opening at once and calls [onDone] with `ranToEnd` false. Does nothing once it is done.
  void skip() => _finish(ranToEnd: false);

  void _onAway() {
    if (_done || _disposed) return;
    if (_away.value) {
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null) {
      _arm();
    }
  }

  void _arm() {
    if (_done || _disposed || _away.value) return;
    _timer = _schedule(const Duration(milliseconds: openingTickMs), _tick);
  }

  void _tick() {
    _timer = null;
    if (_done || _disposed || _away.value) return;
    _elapsedMs += openingTickMs;
    if (_elapsedMs >= totalMs) {
      _elapsedMs = totalMs;
      _finish(ranToEnd: true);
      return;
    }
    notifyListeners();
    _arm();
  }

  void _finish({required bool ranToEnd}) {
    if (_done || _disposed) return;
    _done = true;
    _ranToEnd = ranToEnd;
    _timer?.cancel();
    _timer = null;
    _away.removeListener(_onAway);
    notifyListeners();
    onDone(ranToEnd: ranToEnd);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _away.removeListener(_onAway);
    super.dispose();
  }
}
