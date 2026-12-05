part of 'choice_round.dart';

/// The countdown part of [ChoiceRound]: a time the phones are told is left, instead of the round's own.
/// Part of `choice_round.dart`, so it reads the round's own state. Only what is SENT changes; the end
/// timer, the paused time and when the round closes are never touched here.
extension _ChoiceRoundCountdown on ChoiceRound {
  void _showCountdown(int? leftMs) {
    if (!_isStarted || _isDisposed || isClosed) return;
    if (isPaused) {
      _shownPausedLeftMs = leftMs;
    } else {
      _shownEndsAtMs = leftMs == null ? null : timing.nowMs() + leftMs;
    }
    _sendToConnected();
  }

  /// The shown time left in ms: the frozen one while paused, else what remains until the shown end;
  /// null when no time is shown.
  int? _shownLeftMs() {
    final ends = _shownEndsAtMs;
    if (_shownPausedLeftMs != null || ends == null) return _shownPausedLeftMs;
    final left = ends - timing.nowMs();
    return left < 0 ? 0 : left;
  }

  /// Called by pause(): keeps the shown time left as it is now.
  void _freezeShown() {
    _shownPausedLeftMs = _shownLeftMs();
    _shownEndsAtMs = null;
  }

  /// Called by resume(), before it sends: the frozen shown time runs on again.
  void _thawShown() {
    final frozen = _shownPausedLeftMs;
    _shownPausedLeftMs = null;
    if (frozen != null) _shownEndsAtMs = timing.nowMs() + frozen;
  }

  /// Called by close(): nothing is shown any more.
  void _clearShown() {
    _shownEndsAtMs = null;
    _shownPausedLeftMs = null;
  }

  Map<String, ChoiceOutcome> _heldPicks() => Map.unmodifiable({
    for (final e in _picks.entries)
      e.key: ChoiceOutcome(cardId: e.value.cardId, count: e.value.count, byDefault: e.value.byDefault),
  });
}
