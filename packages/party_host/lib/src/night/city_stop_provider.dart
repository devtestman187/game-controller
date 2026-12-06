import 'dart:async';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:protocol/protocol.dart';

import '../city/art/city_scene.dart';
import '../city/city_snapshot.dart';
import '../city/stop_cards.dart';
import '../city/stop_controller.dart';
import '../city/stop_reveal_steps.dart';
import '../providers.dart';
import '../text/night_text.dart';
import 'city_broadcaster.dart';
import 'city_night_provider.dart';
import 'late_join.dart';
import 'night_flow_controller.dart';
import 'night_flow_provider.dart';
import 'party_night.dart';

/// The least the reveal of every pick stays on the TV, in ms: long enough to read each row, short enough that the
/// night does not stall. A reveal with tiles holds longer, by [revealHoldFor].
const _revealHoldMinMs = 3000;

/// The stop the TV shows now: the controller, a revision that moves with each change, and the reveal once the round
/// has closed.
final class CityStopState {
  /// Groups the running [controller] at [revision]; [reveal] is null while the stop is open. [before] and [after]
  /// are the board before the stop's picks were built and the board after them, set only with a [reveal].
  const CityStopState({required this.controller, required this.revision, this.reveal, this.before, this.after});

  /// The stop that runs.
  final StopController controller;

  /// Moves on with every change of the stop, so a watcher repaints.
  final int revision;

  /// What each seat did, or null while the stop is open.
  final List<StopReveal>? reveal;

  /// The board before the stop's picks were built, or null while the stop is open.
  final CitySnapshot? before;

  /// The board after the stop, or null while the stop is open.
  final CitySnapshot? after;
}

/// What a stop needs to run its choice round on the phones: null when the host is not a server host or no real
/// player (a phone or the host phone's own player, not a simulated one) is there. A test overrides it with a fake.
final cityStopRoundsProvider = Provider<StopRounds?>(_stopRoundsOf);

StopRounds? _stopRoundsOf(Ref ref) {
  final host = ref.watch(gameHostProvider);
  final players = ref.watch(gamePlayersProvider);
  final realIds = {
    for (final p in players)
      if (!p.simulated) p.id,
  };
  final localIds = {
    for (final p in players)
      if ((p.local || p.ownPlayer) && !p.simulated) p.id,
  };
  if (host is! ServerGameHost || realIds.isEmpty) return null;
  final names = {for (final p in players) p.id: NightText.playerName(p.nickname, p.number)};
  return StopRounds(
    nowMs: () => host.nowMs,
    nameOf: (id) => names[id] ?? id,
    listsChoices: (id) =>
        localIds.contains(id) ||
        host.server.snapshot.controllers.any((c) => c.controllerId == id && c.supports(Capability.choices)),
    roundFor: (presentIds, setup, timing) => ChoiceRound(
      server: host.server,
      players: [
        for (final id in presentIds)
          if (realIds.contains(id)) id,
      ],
      localPlayers: localIds,
      setup: setup,
      timing: timing,
    ),
    cities: (night) => CityBroadcaster(server: host.server, night: night, localIds: localIds),
    onRound: (round) {
      final oldPhones = OldPhoneChoices(round: round, host: host, input: host.server.messages)..start();
      StreamSubscription<void>? sub;
      sub = round.changes.listen((_) {
        if (!round.isClosed) return;
        unawaited(oldPhones.dispose());
        unawaited(sub?.cancel());
      });
    },
  );
}

/// [rounds] that also send the city to a round's players, before the round starts and so before its choices; a phone
/// that already holds this very state is skipped, so the build round after a gate pick sends the placed gate.
StopRounds _roundsWithCity(StopRounds rounds, CityBroadcaster cities) => StopRounds(
  roundFor: rounds.roundFor,
  nowMs: rounds.nowMs,
  listsChoices: rounds.listsChoices,
  nameOf: rounds.nameOf,
  onRound: (round) {
    cities.sendTo(round.players);
    rounds.onRound?.call(round);
  },
);

/// The stop after the night's scoreboard, or null while none runs.
final cityStopProvider = NotifierProvider<CityStopNotifier, CityStopState?>(CityStopNotifier.new);

/// Runs the build stop of a City Rush night: see [run].
class CityStopNotifier extends Notifier<CityStopState?> {
  bool _disposed = false;
  StopController? _controller;
  Timer? _revealTimer;
  Completer<void>? _revealDone;
  Completer<void>? _nightEnded;

  @override
  CityStopState? build() {
    ref.onDispose(() {
      _disposed = true;
      _controller?.cancel();
      _revealTimer?.cancel();
      for (final waiting in [_revealDone, _nightEnded]) {
        if (waiting != null && !waiting.isCompleted) waiting.complete();
      }
    });
    return null;
  }

  /// Runs the stop for [round] and completes when it is over: the picks are built on the night, the night is saved,
  /// and the reveal has been shown. Returns at once when no City Rush night runs, no phone can pick, or every seat
  /// is away. The night's pause pauses the stop through [flowController]; the party night ending cancels the stop and
  /// returns without building or saving anything. Phones that joined late enter first, so they are seated in the stop;
  /// the last game's stop ([lastRound]) admits nobody, for no game is left to play.
  Future<void> run(int round, NightFlowController flowController, {bool lastRound = false}) async {
    final night = ref.read(cityNightProvider);
    final rounds = ref.read(cityStopRoundsProvider);
    if (state != null || night == null) return;
    // A stop committed before a restart is not run again: the night goes on as if it had just ended.
    if (night.stopCommitted(round)) return;
    if (!lastRound) admitLatePlayers(ref);
    final seatIds = night.playerIds;
    if (rounds == null || seatIds.every(night.isAbsent)) {
      // The last game's stop that cannot run still ends the night: its final scores wait for this commit.
      if (round >= night.rules.nightGames) ref.read(cityNightProvider.notifier).commitStop(round);
      return;
    }
    // Taken before any pick is built: the stop applies its builds on the night as the round closes.
    final before = citySnapshot(night);
    final cities = rounds.cities?.call(night);
    final controller = StopController(
      night: night,
      seatIds: seatIds,
      rounds: cities == null ? rounds : _roundsWithCity(rounds, cities),
      roundNumber: round,
    );
    _controller = controller;
    var revision = 0;
    // A pause or a resume is no change of the stop's picks, but the panel's hold timer must be set again at once.
    final pausable = _StopPausable(controller, () {
      if (!_disposed && state?.controller == controller && state?.reveal == null) {
        state = CityStopState(controller: controller, revision: ++revision);
      }
    });
    state = CityStopState(controller: controller, revision: revision);
    final sub = controller.changes.listen((_) {
      if (!_disposed) state = CityStopState(controller: controller, revision: ++revision);
    });
    final nightEnded = _nightEnded = Completer<void>();
    final nightSub = ref.listen(partyNightProvider, (_, next) {
      if ((next == null || next.isEndedEarly) && !nightEnded.isCompleted) nightEnded.complete();
    });
    flowController.addPausable(pausable);
    try {
      cities?.attach(seatIds);
      controller.start();
      if (flowController.isPaused) controller.pause();
      final Future<List<StopReveal>?> ended = nightEnded.future.then((_) => null);
      final reveal = await Future.any([controller.result, ended]);
      if (_disposed || reveal == null) return;
      ref.read(cityNightProvider.notifier).commitStop(round);
      final after = citySnapshot(night);
      final holdMs = _revealHoldMsOf(before: before, after: after, reveal: reveal);
      state = CityStopState(controller: controller, revision: ++revision, reveal: reveal, before: before, after: after);
      await Future.any([_holdReveal(holdMs), nightEnded.future]);
    } finally {
      flowController.removePausable(pausable);
      cities?.dispose();
      unawaited(sub.cancel());
      nightSub.close();
      controller.cancel();
      _controller = null;
      _nightEnded = null;
      _revealTimer?.cancel();
      _revealTimer = null;
      _revealDone = null;
      if (!_disposed) state = null;
    }
  }

  /// How long the reveal of [reveal] holds, in ms: its tile steps from [revealHoldFor], never under [_revealHoldMinMs].
  int _revealHoldMsOf({required CitySnapshot before, required CitySnapshot after, required List<StopReveal> reveal}) {
    final steps = revealSteps(before: before, after: after, reveal: reveal);
    return max(_revealHoldMinMs, revealHoldFor(steps));
  }

  /// Waits [holdMs] on the night's schedule, or until this is disposed.
  Future<void> _holdReveal(int holdMs) {
    final done = Completer<void>();
    _revealDone = done;
    final wait = Duration(milliseconds: holdMs);
    final schedule = ref.read(nightScheduleProvider);
    _revealTimer = schedule == null ? Timer(wait, done.complete) : schedule(wait, done.complete);
    return done.future;
  }
}

/// Joins the stop to the night's pause.
final class _StopPausable implements NightPausable {
  _StopPausable(this._controller, this._onChange);

  final StopController _controller;

  /// Tells the provider the pause state moved, so it moves its revision and the panel re-reads the hold.
  final void Function() _onChange;

  @override
  void pause() {
    _controller.pause();
    _onChange();
  }

  @override
  void resume() {
    _controller.resume();
    _onChange();
  }
}
