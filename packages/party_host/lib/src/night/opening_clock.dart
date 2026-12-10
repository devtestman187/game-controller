import 'dart:async';

import 'package:flutter/foundation.dart';

import 'night_flow_controller.dart' show NightSchedule;
import 'opening_plan.dart';

/// How often the clock moves on, in milliseconds. The elapsed time is counted in these steps, so it is the same on
/// real time and on a fake [NightSchedule].
const openingTickMs = 100;

/// The opening's card clock. It starts when built and shows the plan's beats as cards, one at a time. No time ends a
/// card: [next] moves to the next one, and [next] on the last card ends the opening (`ranToEnd` true); [skip] ends it
/// too (false). The seen flag needs that difference. [onDone] is called once.
///
/// The clock still ticks every [openingTickMs] so a card's city animation loops as its demo ([beatMs] wraps at the
/// beat's own length) and the tokens' glide runs from the opening's start ([elapsedMs]).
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
  int _beat = 0;
  int _beatStartMs = 0;
  bool _done = false;
  bool _ranToEnd = false;
  bool _disposed = false;

  /// The opening's length if every card played once, in milliseconds. Nothing ends on it.
  int get totalMs => plan.totalSeconds * 1000;

  /// How long the opening has been showing, in milliseconds, from its start; it keeps counting past [totalMs] and
  /// does not move while the host is away.
  int get elapsedMs => _elapsedMs;

  /// The index of the card showing, in [OpeningPlan.beats]; set by [next], the last one once the opening is done.
  int get beat => _beat;

  /// How far into the showing card's demo loop it is, in milliseconds: counted from when the card appeared and
  /// wrapped at the beat's own length ([OpeningBeat.seconds]).
  int get beatMs => (_elapsedMs - _beatStartMs) % (plan.beats[_beat].seconds * 1000);

  /// Moves to the next card; on the last card it ends the opening and calls [onDone] with `ranToEnd` true. Does
  /// nothing once it is done.
  void next() {
    if (_done || _disposed) return;
    if (_beat >= plan.beats.length - 1) {
      _finish(ranToEnd: true);
      return;
    }
    _beat++;
    _beatStartMs = _elapsedMs;
    notifyListeners();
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
