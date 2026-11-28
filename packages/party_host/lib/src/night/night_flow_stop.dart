part of 'night_flow_controller.dart';

/// The stop between a game's scoreboard and the next card.
extension on NightFlowController {
  /// Runs [stopHook] when set and goes on when it completes; a hook that throws is logged and ends the stop too, as
  /// the stop is a boundary the night must not hang on.
  void _stop(int round) {
    final hook = stopHook;
    if (hook == null) {
      _afterStop(round);
      return;
    }
    _stopRound = round;
    final done = Future<void>.sync(() => hook(round, round == _flow.rounds));
    unawaited(
      done.then(
        (_) => _stopEnded(round),
        onError: (Object error) {
          _log('night stop failed at round $round: $error');
          _stopEnded(round);
        },
      ),
    );
  }

  /// The stop of [round] is over: the night moves on, or when paused waits for [resume].
  void _stopEnded(int round) {
    if (_disposed || _stopRound != round) return;
    _stopRound = null;
    if (_flow.paused) {
      _heldRound = round;
      return;
    }
    _afterStop(round);
  }

  /// The next how-to card, or for the last round the ceremony and then the end.
  void _afterStop(int round) {
    if (round < _flow.rounds) {
      _howTo(round + 1);
    } else {
      if (_apply(const NightCeremony())) _after(pacing.ceremony, () => _apply(const NightEnded()));
    }
  }
}
