/// One build stop (M17 stop3a): a choice round where every present player picks Build or Save at once, and the
/// picks are applied to the [CityNight] when the round closes. At the gate game the sole winner picks a rival first,
/// in a 10 s round of their own (M17 gate3a); the build round follows. It holds no screen and no night flow; the
/// night wiring attaches the pause and the old-phone fallback through `onRound`.
library;

import 'dart:async';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';

import '../text/shop_text.dart';
import 'city_night.dart';
import 'gate_round.dart';
import 'rules.dart';
import 'stop_cards.dart';

/// How long a build stop lasts, from start (owner Q-J: 30 s or less).
const stopDuration = Duration(seconds: 30);

/// How long a phone may be away at a stop before it gets the default, Save. It equals [stopDuration], so an away phone
/// holds its seat to the deadline and gets the default only when the stop closes (owner Q4: 30 s).
const stopGrace = Duration(seconds: 30);

/// How long a build stop waits after every seat is locked in before it closes and reveals (owner D4: about 2 s), so
/// the last player can still undo their lock.
const lockInHold = Duration(seconds: 2);

/// Answers whether a seat may see the choices capability's cards; every seat may by default.
bool _allListChoices(String _) => true;

/// Names a player by their id, for a night wiring that has no better name.
String _idAsName(String id) => id;

/// What a stop needs from the night wiring to run its choice round.
final class StopRounds {
  /// Creates the round wiring: [roundFor] builds the round, [nowMs] is the clock, [onRound] sees the round first,
  /// [listsChoices] says which seats may be offered the choice cards, and [nameOf] names a gate card's rival.
  const StopRounds({
    required this.roundFor,
    required this.nowMs,
    this.onRound,
    this.listsChoices = _allListChoices,
    this.nameOf = _idAsName,
  });

  /// Builds the choice round for the players present at the stop, so the night wiring picks the server.
  final ChoiceRound Function(List<String> presentIds, ChoiceRoundSetup setup, ChoiceTiming timing) roundFor;

  /// The clock, in ms, the time left is counted on.
  final int Function() nowMs;

  /// Called with the round just before it starts, to attach the pause and the old-phone fallback.
  final void Function(ChoiceRound round)? onRound;

  /// Whether the player's phone lists the choices capability or is the host phone itself; an old app is false and
  /// is offered no Roadworks.
  final bool Function(String playerId) listsChoices;

  /// The name a gate card shows for a rival's player id; the id itself by default.
  final String Function(String id) nameOf;
}

/// One build stop. Build one, call [start], and await [result] for what each seat did.
final class StopController {
  /// Creates a stop for [seatIds] on [night], run through [rounds]. [roundNumber] is the round number a phone's
  /// pick must name.
  StopController({required this.night, required this.seatIds, required this.rounds, this.roundNumber = 1});

  /// The night the stop's results are applied to.
  final CityNight night;

  /// Every seat of the stop, in slot order; results are applied and revealed in this order.
  final List<String> seatIds;

  /// How the choice round is built and timed.
  final StopRounds rounds;

  /// The round number the phones' picks name.
  final int roundNumber;

  final _done = Completer<List<StopReveal>>();
  final _changes = StreamController<void>.broadcast();
  final _absentIds = <String>[];
  ChoiceRound? _round;
  StreamSubscription<void>? _roundSub;
  int _endsAtMs = 0;
  int? _pausedAtMs;
  Timer? _holdTimer;
  int? _holdLeftMs;
  int _holdCountedFromMs = 0;
  bool _isRunning = false;
  bool _isPicking = false;
  List<String> _present = const [];
  String? _gatePicker;
  String? _gateTarget;

  /// What each seat did, in seat order, once the round has closed and its results are applied. Never completes
  /// when the stop is cancelled.
  Future<List<StopReveal>> get result => _done.future;

  /// The choice round, or null before [start] or when nobody was present.
  ChoiceRound? get round => _round;

  /// The players whose pick is locked in, or set by the default.
  Set<String> get lockedIds => _round?.lockedIds ?? const {};

  /// Fires after every pick and at the close; done once the stop has finished or been cancelled.
  Stream<void> get changes => _changes.stream;

  /// Whether the stop has started and not yet ended.
  bool get isRunning => _isRunning;

  /// Whether the gate pick round is open: the winner is choosing a rival and the build round has not begun.
  bool get isGatePick => _isPicking;

  /// The id of the gate winner while the pick round is open, else null.
  String? get gatePicker => _isPicking ? _gatePicker : null;

  /// The id of the gate winner once the gate pick has begun, kept after the pick closes; null before it begins.
  String? get gateWinner => _gatePicker;

  /// The id of the rival the gate was placed on, else null: before the pick ends, and when no pick was made.
  String? get gateTarget => _gateTarget;

  /// The whole seconds left, counted on the clock and never below 0. Frozen while the round is paused.
  int get secondsLeft {
    if (!_isRunning) return 0;
    final at = _pausedAtMs ?? rounds.nowMs();
    final leftMs = _endsAtMs - at;
    return leftMs <= 0 ? 0 : (leftMs + Duration.millisecondsPerSecond - 1) ~/ Duration.millisecondsPerSecond;
  }

  /// Auto-saves the absent seats at once and starts the round for the present ones. Does nothing once started.
  void start() {
    if (_isRunning || _done.isCompleted || _round != null) return;
    _isRunning = true;
    _endsAtMs = rounds.nowMs() + stopDuration.inMilliseconds;
    for (final id in seatIds) {
      if (night.isAbsent(id)) {
        _absentIds.add(id);
        night.saveBolts(id);
      }
    }
    final present = [
      for (final id in seatIds)
        if (!_absentIds.contains(id)) id,
    ];
    if (present.isEmpty) {
      _finish(const {});
      return;
    }
    _present = present;
    final winner = gateWinnerOf(night);
    final isGatePick =
        gatePickDue(night, roundNumber) &&
        winner != null &&
        present.contains(winner) &&
        rounds.listsChoices(winner) &&
        gateRivals(night, winner).isNotEmpty;
    if (isGatePick) {
      _startGatePick(winner);
    } else {
      _startBuildRound();
    }
  }

  /// Starts the pick round where only the gate [winner] chooses a rival, for [gatePickDuration].
  void _startGatePick(String winner) {
    _isPicking = true;
    _gatePicker = winner;
    _endsAtMs = rounds.nowMs() + gatePickDuration.inMilliseconds;
    final setup = ChoiceRoundSetup(
      round: roundNumber,
      title: ShopText.gatePickTitle,
      cardsFor: (id) => gateCards(night, id, nameOf: rounds.nameOf),
    );
    final timing = ChoiceTiming(duration: gatePickDuration, grace: stopGrace, nowMs: rounds.nowMs);
    _begin(rounds.roundFor([winner], setup, timing));
  }

  /// Starts the Build and Save round for every present seat, for [stopDuration] from now.
  void _startBuildRound() {
    _endsAtMs = rounds.nowMs() + stopDuration.inMilliseconds;
    final timing = ChoiceTiming(duration: stopDuration, grace: stopGrace, nowMs: rounds.nowMs);
    _begin(rounds.roundFor(_present, _setup(), timing));
  }

  void _begin(ChoiceRound round) {
    _round = round;
    _roundSub = round.changes.listen(_onRoundChange);
    rounds.onRound?.call(round);
    round.start();
  }

  /// Places the gate the winner picked, if any, closes the pick round and starts the build round.
  void _endGatePick(ChoiceRound pick) {
    _isPicking = false;
    final winner = pick.players.single;
    final outcome = pick.outcomes[winner];
    final target = outcome == null || outcome.byDefault ? null : gateTargetOfCard(outcome.cardId);
    if (target != null && gateRivals(night, winner).contains(target)) {
      night.board.placeGate(gateOn(night, target));
      _gateTarget = target;
    }
    unawaited(_roundSub?.cancel());
    _roundSub = null;
    unawaited(pick.dispose());
    _startBuildRound();
  }

  /// Freezes the round and the clock; the end time moves by the pause. Does nothing unless the round is running.
  void pause() {
    final round = _round;
    if (round == null || !_isRunning || round.isPaused) return;
    final pausedAtMs = rounds.nowMs();
    _pausedAtMs = pausedAtMs;
    round.pause();
    final holdLeftMs = _holdLeftMs;
    if (holdLeftMs != null) {
      _holdTimer?.cancel();
      _holdTimer = null;
      _holdLeftMs = max(0, holdLeftMs - (pausedAtMs - _holdCountedFromMs));
    }
  }

  /// Ends a pause: the end time moves by the time paused.
  void resume() {
    final round = _round;
    final pausedAt = _pausedAtMs;
    if (round == null || !round.isPaused) return;
    _endsAtMs += rounds.nowMs() - (pausedAt ?? rounds.nowMs());
    _pausedAtMs = null;
    round.resume();
    final holdLeftMs = _holdLeftMs;
    if (holdLeftMs != null) _startHold(round, holdLeftMs);
  }

  /// Ends the stop without applying any pick and closes [changes], whatever the state. The absent seats keep the
  /// auto-save they already got.
  void cancel() {
    _stopHold();
    if (_isRunning) {
      _isRunning = false;
      unawaited(_roundSub?.cancel());
      _roundSub = null;
      unawaited(_round?.dispose());
    }
    if (!_changes.isClosed) unawaited(_changes.close());
  }

  ChoiceRoundSetup _setup() => ChoiceRoundSetup(
    round: roundNumber,
    title: ShopText.title,
    currency: ShopText.currency,
    defaultId: stopSaveId,
    cardsFor: _cardsFor,
  );

  List<ChoiceCard> _cardsFor(String playerId) => stopCards(
    bolts: night.bolts(playerId),
    tileCost: night.rules.tileCost,
    buildCap: night.rules.buildCap,
    tilesLeft: night.tilesLeft(playerId),
    nextTileGated: night.nextTileGated(playerId),
    roadworks: rounds.listsChoices(playerId) && night.roadworksFor(playerId),
  );

  void _onRoundChange(void _) {
    final round = _round;
    if (round == null || !_isRunning) return;
    if (round.isClosed) {
      if (_isPicking) {
        _endGatePick(round);
      } else {
        _finish(round.outcomes);
      }
    } else {
      if (!_isPicking) _syncHold(round);
      if (!_changes.isClosed) _changes.add(null);
    }
  }

  /// Starts the lock-in hold afresh when every seat of the round is locked (a seat with its default applied counts),
  /// else drops it: any change that unlocks a seat or alters a pick starts the count again.
  void _syncHold(ChoiceRound round) {
    _stopHold();
    final locked = round.lockedIds;
    if (round.players.every(locked.contains)) _startHold(round, lockInHold.inMilliseconds);
  }

  /// Counts [leftMs] of hold from now; a paused round keeps it frozen until [resume].
  void _startHold(ChoiceRound round, int leftMs) {
    _holdLeftMs = leftMs;
    _holdCountedFromMs = rounds.nowMs();
    _holdTimer?.cancel();
    _holdTimer = round.isPaused ? null : Timer(Duration(milliseconds: leftMs), _onHoldEnd);
  }

  void _onHoldEnd() {
    _holdTimer = null;
    _holdLeftMs = null;
    _round?.close();
  }

  void _stopHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _holdLeftMs = null;
  }

  /// Applies [outcomes] once, in seat order, and completes [result].
  void _finish(Map<String, ChoiceOutcome> outcomes) {
    if (_done.isCompleted) return;
    _isRunning = false;
    _stopHold();
    final reveals = [
      for (final id in seatIds)
        if (_absentIds.contains(id))
          StopReveal(playerId: id, builds: 0, saved: true, byDefault: true)
        else
          _apply(id, outcomes[id]),
    ];
    unawaited(_roundSub?.cancel());
    _roundSub = null;
    if (!_changes.isClosed) {
      _changes.add(null);
      unawaited(_changes.close());
    }
    _done.complete(reveals);
  }

  /// Applies one present player's outcome to the night and returns what it was.
  StopReveal _apply(String id, ChoiceOutcome? outcome) {
    final byDefault = outcome?.byDefault ?? true;
    final isAway = night.isAbsent(id);
    if (outcome?.cardId == stopRoadworksId && !isAway && night.roadworksFor(id)) {
      night.crewBuild(id);
      return StopReveal(playerId: id, builds: 1, saved: false, byDefault: byDefault, roadCrew: true);
    }
    final isBuild = outcome?.cardId == stopBuildId && !isAway;
    if (isBuild) {
      final count = outcome?.count ?? 1;
      final cost = night.rules.tileCost;
      if (night.nextTileGated(id)) {
        if (night.bolts(id) >= cost) {
          night.spend(id, cost);
          night.board.openGate();
          return StopReveal(playerId: id, builds: 0, saved: false, byDefault: byDefault, openedGate: true);
        }
      } else if (count >= 1 &&
          count <= night.rules.buildCap &&
          count <= night.tilesLeft(id) &&
          night.bolts(id) >= tileBuildCost(count, tileCost: cost)) {
        night.build(id, count);
        return StopReveal(playerId: id, builds: count, saved: false, byDefault: byDefault);
      }
    }
    night.saveBolts(id);
    return StopReveal(playerId: id, builds: 0, saved: true, byDefault: byDefault);
  }
}
