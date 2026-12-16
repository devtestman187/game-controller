import 'dart:async';
import 'dart:collection';

import 'package:connection/connection.dart';
import 'package:flutter/foundation.dart';

import 'night_director.dart';
import 'night_flow.dart';

part 'night_flow_stop.dart';

/// Starts a timer that calls [fire] after [after]; a test hands in a fake clock instead of real time.
typedef NightSchedule = Timer Function(Duration after, void Function() fire);

Timer _realTimer(Duration after, void Function() fire) => Timer(after, fire);

/// What the controller does to a round for the host: starts it, or plays another one in its place.
abstract interface class NightRoundHooks {
  /// Starts [round] ([lastRound]: it is the night's last); true when it started, false to stay at the how-to card.
  bool startRound(int round, bool lastRound);

  /// Plays [round] again, with the same game when [sameGame] or another one.
  void replaceRound(int round, {required bool sameGame});
}

/// Something the night pauses and resumes with the round in play, such as a choice round (owner decision Q1 A, Q3 A):
/// the controller calls [pause] when the host pauses and [resume] when the round carries on or ends.
abstract interface class NightPausable {
  /// The round in play is paused: its timers and its picks freeze.
  void pause();

  /// The round in play carries on.
  void resume();
}

/// Avatar id of a player: the colour and accessory they were given, or `player<number>` when they have none.
String _avatarId(GamePlayer player) => player.character?.id ?? 'player${player.number}';

/// How long each card stays before the night moves on by itself.
final class NightPacing {
  /// Pacing of a night; the defaults keep the gap between two rounds under [maxGap]. A [Duration] cannot be compared
  /// in a const constructor, so [isPlayable] is what the controller asserts.
  const NightPacing({
    this.setup = const Duration(seconds: 3),
    this.howTo = const Duration(seconds: 6),
    this.results = const Duration(seconds: 6),
    this.scoreboard = const Duration(seconds: 8),
    this.ceremony = const Duration(seconds: 8),
  });

  /// The shortest a how-to card may stay, so a player can read it.
  static const minHowTo = Duration(seconds: 5);

  /// The longest a how-to card may stay, so the night does not drag.
  static const maxHowTo = Duration(seconds: 10);

  /// The longest gap between one scoreboard and the next round's how-to card, so the TV never idles (plan n1f).
  static const maxGap = Duration(seconds: 15);

  /// Whether the how-to card stays [minHowTo] to [maxHowTo] and the gap between two rounds stays under [maxGap].
  bool get isPlayable => howTo >= minHowTo && howTo <= maxHowTo && scoreboard + howTo < maxGap;

  /// The start card, before round 1's how-to card.
  final Duration setup;

  /// A round's how-to card, before the round starts.
  final Duration howTo;

  /// The round's end, before its scoreboard.
  final Duration results;

  /// A scoreboard, before the next how-to card or the ceremony.
  final Duration scoreboard;

  /// The last-round ceremony, before the night ends.
  final Duration ceremony;
}

/// Moves a night from card to card on its own and logs every [NightEvent] it emits (plan n1f). The host starts and ends
/// each round: [hooks] starts it after the how-to card, and [roundEnded] says it is over.
final class NightFlowController {
  /// A night of [rounds] rounds, not begun yet. [onEvent] hears each accepted event; [log] gets short lines about a
  /// stop that failed.
  NightFlowController({
    required int rounds,
    this.pacing = const NightPacing(),
    NightSchedule? schedule,
    this.onEvent,
    LogSink? log,
  }) : assert(pacing.isPlayable, 'the pacing keeps how-to cards and gaps in range'),
       _schedule = schedule ?? _realTimer,
       _log = log ?? ((_) {}),
       _flow = NightFlow.start(rounds);

  /// A night resumed after [playedRounds] rounds (1 up to [rounds]): replays them without telling [onEvent], ends
  /// at the last played round's scoreboard and arms the step after it.
  NightFlowController.resumed({
    required int rounds,
    required int playedRounds,
    this.pacing = const NightPacing(),
    NightSchedule? schedule,
    this.onEvent,
    LogSink? log,
  }) : assert(playedRounds >= 1 && playedRounds <= rounds, 'a resumed night has played 1 to rounds rounds'),
       assert(pacing.isPlayable, 'the pacing keeps how-to cards and gaps in range'),
       _schedule = schedule ?? _realTimer,
       _log = log ?? ((_) {}),
       _flow = NightFlow.start(rounds) {
    _apply(NightSetup(rounds), notify: false);
    for (var round = 1; round <= playedRounds; round++) {
      final lastRound = round == rounds;
      _apply(NightHowTo(round), notify: false);
      _apply(NightRoundStarted(round, lastRound), notify: false);
      _apply(NightRoundEnded(round, lastRound), notify: false);
      _apply(NightScoreboard(round, lastRound), notify: false);
    }
    _armScoreboard(playedRounds);
  }

  /// How long each card stays.
  final NightPacing pacing;
  final NightSchedule _schedule;
  final LogSink _log;

  /// Hears each accepted event, except the replayed ones of a resumed night.
  final void Function(NightEvent)? onEvent;

  final List<NightEvent> _events = [];
  NightFlow _flow;
  Timer? _timer;
  void Function()? _pending;
  bool _disposed = false;
  final List<NightPausable> _pausables = [];

  /// The avatar id of each player in the roster, by player id; null until the first [rosterChanged].
  Map<String, String>? _roster;

  /// Joins and leaves that came during a round, emitted right after the round's end.
  final List<NightEvent> _queued = [];

  /// A stop between a game's scoreboard and the next card, run after the scoreboard's wait with the round and whether it
  /// was the last; the night stays at the scoreboard until the future completes. Null: no stop.
  Future<void> Function(int round, bool lastRound)? stopHook;

  /// The round whose stop is running (null when none), and the one whose stop ended paused: it moves on at [resume].
  int? _stopRound, _heldRound;

  /// Whether a stop is running now.
  bool get isStopActive => _stopRound != null;

  /// The last round's number while the flow waits at that round's how-to card (the full-screen "double points" beat on
  /// the host), else null. It follows every accepted event, replayed ones included; [startNow] ends it.
  final ValueNotifier<int?> lastRoundBeat = ValueNotifier<int?>(null);

  /// Where the night is now.
  NightFlow get flow => _flow;

  /// Every event the flow accepted, in order, the replayed ones of a resumed night included.
  List<NightEvent> get events => UnmodifiableListView(_events);

  /// The host's side of a round; while null the flow waits at each how-to card for [startNow].
  NightRoundHooks? hooks;

  /// Why the round's game was chosen, asked as each how-to card is emitted; null gives no reason (a host pick). The
  /// replayed rounds of a resumed night are not asked. Set it right after construction, before [begin] or [startNow].
  DirectorReason? Function(int round)? reasonFor;

  /// Starts the night: the start card, then round 1's how-to card. Only at the start with nothing emitted.
  void begin() {
    if (_disposed || _events.isNotEmpty || !_apply(NightSetup(_flow.rounds))) return;
    _after(pacing.setup, () => _howTo(1));
  }

  /// The host starts the next round now: from the start card or a scoreboard through its how-to card, from a how-to
  /// card straight to the round. It never calls [hooks]; in any other stage it does nothing.
  void startNow() {
    if (_disposed || _stopRound != null || _heldRound != null) return;
    if (_events.isEmpty) begin();
    switch (_flow.stage) {
      case NightStage.setup || NightStage.scoreboard when !_flow.isLastRound:
        _clearWait();
        final next = _flow.round + 1;
        if (_emitHowTo(next)) _apply(NightRoundStarted(next, next == _flow.rounds));
      case NightStage.howTo:
        _clearWait();
        _apply(NightRoundStarted(_flow.round, _flow.isLastRound));
      default:
    }
  }

  /// Starts the round of a how-to card whose wait ran out while a screen over the frame was up (the game settings): the
  /// step the timer runs, once more. Nothing while the wait still runs or the flow is not at a how-to card.
  void retryHowTo() {
    if (_disposed || _flow.stage != NightStage.howTo || _timer != null) return;
    final round = _flow.round;
    final last = _flow.isLastRound;
    if (hooks?.startRound(round, last) ?? false) _apply(NightRoundStarted(round, last));
  }

  /// The round in play is over: its end, then its scoreboard after the results' pause. Only while a round is played.
  /// A round that ends paused carries on no more: the pausables resume, with no event of their own.
  void roundEnded() {
    if (_disposed || _flow.stage != NightStage.round) return;
    final round = _flow.round;
    final last = _flow.isLastRound;
    final wasPaused = _flow.paused;
    _apply(NightRoundEnded(round, last));
    if (wasPaused) _resumePausables();
    _emitQueued();
    _after(pacing.results, () {
      if (_apply(NightScoreboard(round, last))) _armScoreboard(round);
    });
  }

  /// Adds [pausable] to those the night pauses and resumes with the round in play.
  void addPausable(NightPausable pausable) {
    if (!_pausables.contains(pausable)) _pausables.add(pausable);
  }

  /// Takes [pausable] out: the night no longer pauses or resumes it.
  void removePausable(NightPausable pausable) => _pausables.remove(pausable);

  /// Whether the round in play is paused.
  bool get isPaused => _flow.paused;

  /// Pauses the round in play: emits NightPaused, then pauses every pausable. False, and nothing happens, when the flow
  /// does not accept a pause now (a how-to card, a scoreboard with no stop running, or a round already paused).
  bool pause() {
    if (_flow.stage == NightStage.scoreboard && !isStopActive) return false;
    if (!_apply(NightPaused(_flow.round))) return false;
    for (final pausable in List.of(_pausables)) {
      pausable.pause();
    }
    return true;
  }

  /// Carries the paused round on: emits NightResumed, then resumes every pausable; a stop that ended during the pause
  /// then lets the night move on. False when the round is not paused.
  bool resume() {
    if (!_apply(NightResumed(_flow.round))) return false;
    _resumePausables();
    final held = _heldRound;
    if (held != null) {
      _heldRound = null;
      _afterStop(held);
    }
    return true;
  }

  /// Ends the round in play before it is played out (a host skip), without using up a round: the flow stays where it is
  /// and the round's game is replaced by another one. At a how-to card the card's full wait starts again.
  bool skip({NightReason reason = NightReason.host}) =>
      _replace(NightRoundSkipped(_flow.round, reason), sameGame: false);

  /// Plays the round in play again with the same game and new content, without using up a round. At a how-to card
  /// the card's full wait starts again.
  bool reroll({NightReason reason = NightReason.host}) =>
      _replace(NightRoundRerolled(_flow.round, reason), sameGame: true);

  /// Records the players now in the night. The first call only records them; a later call emits a join for each new
  /// player and a leave for each missing one. Between rounds these are emitted at once; in a round they wait for the
  /// round to end. A roster change never starts, stops or delays a timer.
  void rosterChanged(List<GamePlayer> players) {
    if (_disposed) return;
    final before = _roster;
    final now = {for (final player in players) player.id: _avatarId(player)};
    _roster = now;
    if (before == null) return;
    for (final entry in now.entries) {
      if (!before.containsKey(entry.key)) _rosterEvent(NightPlayerJoined(entry.value, _flow.round));
    }
    for (final entry in before.entries) {
      if (!now.containsKey(entry.key)) _rosterEvent(NightPlayerLeft(entry.value, _flow.round, NightReason.playerLeft));
    }
  }

  /// Runs the waiting step now, and the timer then does nothing; nothing happens when no step waits.
  void next() {
    final step = _pending;
    if (_disposed || step == null) return;
    _clearWait();
    step();
  }

  /// Stops any waiting step; every later call does nothing.
  void dispose() {
    _disposed = true;
    _pausables.clear();
    _queued.clear();
    _clearWait();
    lastRoundBeat.dispose();
  }

  bool _apply(NightEvent event, {bool notify = true}) {
    final moved = _flow.apply(event);
    if (_disposed || moved == null) return false;
    _flow = moved;
    _events.add(event);
    lastRoundBeat.value = _flow.stage == NightStage.howTo && _flow.isLastRound ? _flow.round : null;
    if (notify) onEvent?.call(event);
    return true;
  }

  /// Emits a how-to card, and the doubled announcement with the last round's.
  bool _emitHowTo(int round) {
    if (!_apply(NightHowTo(round, reason: reasonFor?.call(round)))) return false;
    if (round == _flow.rounds) _apply(NightLastRoundDoubled(round));
    return true;
  }

  void _howTo(int round) {
    if (!_emitHowTo(round)) return;
    _armHowTo(round);
  }

  /// Waits a full how-to card, then starts [round] if the host does.
  void _armHowTo(int round) {
    final last = round == _flow.rounds;
    _after(pacing.howTo, () {
      if (hooks?.startRound(round, last) ?? false) _apply(NightRoundStarted(round, last));
    });
  }

  /// Replaces the round in play with [event]'s effect; the flow must accept [event] now.
  bool _replace(NightEvent event, {required bool sameGame}) {
    final round = _flow.round;
    if (!_apply(event)) return false;
    hooks?.replaceRound(round, sameGame: sameGame);
    if (_flow.stage == NightStage.howTo) _armHowTo(round);
    return true;
  }

  /// Carries the paused round's pausables on; the flow has already left the pause.
  void _resumePausables() {
    for (final pausable in List.of(_pausables)) {
      pausable.resume();
    }
  }

  /// Emits a join or a leave the flow accepts now; in a round, where it does not, it waits for the round to end.
  void _rosterEvent(NightEvent event) {
    if (_apply(event) || _flow.stage != NightStage.round) return;
    _queued.add(event);
  }

  /// Emits the joins and leaves that waited for the round to end, in order, and empties the queue.
  void _emitQueued() {
    final queued = List.of(_queued);
    _queued.clear();
    for (final event in queued) {
      _apply(event);
    }
  }

  /// After a scoreboard: the next how-to card, or for the last round the ceremony and then the end.
  void _armScoreboard(int round) => _after(pacing.scoreboard, () => _stop(round));

  /// Waits [pause], then runs [step]; the one timer that waits is replaced.
  void _after(Duration pause, void Function() step) {
    _clearWait();
    _pending = step;
    _timer = _schedule(pause, next);
  }

  void _clearWait() {
    _timer?.cancel();
    _timer = null;
    _pending = null;
  }
}
