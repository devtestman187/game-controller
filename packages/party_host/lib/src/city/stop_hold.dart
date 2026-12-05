/// The lock-in hold of a build stop: the countdown that runs once every seat is locked, with its pause arithmetic.
library;

import 'dart:async';
import 'dart:math';

import 'package:connection/connection.dart';

/// One hold: the time left on a clock the caller reads, the locked picks it was started for, and the timer that ends
/// it. The stop controller keeps one, feeds it every round change, freezes it with the stop and reads its time left.
final class StopHold {
  /// Creates an idle hold that calls [onEnd] when a running hold has counted down to zero.
  StopHold(this._onEnd);

  final void Function() _onEnd;
  Timer? _timer;
  int? _leftMs;
  int _countedFromMs = 0;
  String? _signature;

  /// Whether a hold is counting or frozen.
  bool get isRunning => _leftMs != null;

  /// Keeps the hold in step with [round] after a change, on the clock reading [nowMs] (the paused one while the stop
  /// is paused) with the stop ending at [endsAtMs]. A seat that is not locked drops the hold, and the phones are told
  /// the real time left again. With every seat locked (a default counts), a hold that runs for the same locked picks
  /// goes on untouched; else a fresh hold of min([maxMs], the stop's time left) starts, frozen while the round is
  /// paused, and the phones are told it. No time left means the round is closing: no hold, and a running one is
  /// dropped with the phones told the round's own time.
  void sync(ChoiceRound round, {required int nowMs, required int endsAtMs, required int maxMs}) {
    final locked = round.lockedIds;
    if (!round.players.every(locked.contains)) {
      if (!isRunning) return;
      stop();
      round.showCountdown(null);
      return;
    }
    final picks = round.heldPicks;
    final signature = [for (final id in round.players) '$id:${picks[id]?.cardId}:${picks[id]?.count}'].join('|');
    if (isRunning && _signature == signature) return;
    final leftMs = min(maxMs, endsAtMs - nowMs);
    if (leftMs <= 0) {
      final wasRunning = isRunning;
      stop();
      if (wasRunning) round.showCountdown(null);
      return;
    }
    stop();
    _leftMs = leftMs;
    _countedFromMs = nowMs;
    _signature = signature;
    if (!round.isPaused) _timer = Timer(Duration(milliseconds: leftMs), _end);
    round.showCountdown(leftMs);
  }

  /// The time left in ms as of [nowMs], never below 0; the frozen value while paused; null when no hold runs.
  int? leftMsAt(int nowMs) {
    final left = _leftMs;
    if (left == null || _timer == null) return left;
    return max(0, left - (nowMs - _countedFromMs));
  }

  /// [leftMsAt] in whole seconds, rounded up; null when no hold runs.
  int? secondsLeftAt(int nowMs) {
    final left = leftMsAt(nowMs);
    return left == null ? null : (left + Duration.millisecondsPerSecond - 1) ~/ Duration.millisecondsPerSecond;
  }

  /// Freezes the running hold at [nowMs]. Does nothing when none runs.
  void pause(int nowMs) {
    final left = leftMsAt(nowMs);
    if (left == null) return;
    _timer?.cancel();
    _timer = null;
    _leftMs = left;
  }

  /// Continues a frozen hold from [nowMs] with the time that was left.
  void resume(int nowMs) {
    final left = _leftMs;
    if (left == null || _timer != null) return;
    _countedFromMs = nowMs;
    _timer = Timer(Duration(milliseconds: left), _end);
  }

  /// Drops the hold, running or frozen.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _leftMs = null;
    _signature = null;
  }

  void _end() {
    stop();
    _onEnd();
  }
}
