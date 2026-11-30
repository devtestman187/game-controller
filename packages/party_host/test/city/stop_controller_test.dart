import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';

const _seats = ['a', 'b', 'c', 'd'];

/// How far past a deadline a fake-clock test steps, in ms, so a timer due at the deadline has fired.
const _pastDeadlineMs = 1;

/// The fake-clock reading a test pauses at, in ms.
const _pauseAtMs = 4000;

/// How long a test stays paused, in ms.
const _pausedForMs = 10000;

final class _Clock {
  int ms = 1000;
}

final class _Rig {
  _Rig(this.server, this.night, this.clock, this.controller);

  final HostServer server;
  final CityNight night;
  final _Clock clock;
  final StopController controller;

  List<String> presentIds = [];
  ChoiceRoundSetup? setup;
  ChoiceTiming? timing;
}

/// Moves the fake timers and the injected clock on by [ms] together.
Future<void> _advance(WidgetTester tester, _Clock clock, int ms) async {
  clock.ms += ms;
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

/// Every seat's phone lists the choices capability; the default for [_rig].
bool _seesAll(String _) => true;

/// A started host with no phones, a night of [_seats] and a stop controller; [absent] seats are set away, and
/// [listsChoices] says which seats' phones list the choices capability.
/// [placed] makes 'a' the sole winner of the last round; [gateRound] runs the stop as the gate game.
Future<_Rig> _rig({
  Set<String> absent = const {},
  bool Function(String) listsChoices = _seesAll,
  bool placed = false,
  bool gateRound = false,
}) async {
  final link = InProcessListener();
  final server = HostServer(hostId: 'host-1', hostName: 'Test TV', appVersion: 'test', listeners: [link]);
  await server.start();
  final night = CityNight.start(playerIds: _seats);
  if (placed) night.applyRound(const StubRoundPlacing());
  for (final id in absent) {
    night.setAbsent(id, true);
  }
  final clock = _Clock();
  late final _Rig rig;
  final controller = StopController(
    night: night,
    seatIds: _seats,
    roundNumber: gateRound ? night.rules.gateGame : 1,
    rounds: StopRounds(
      nowMs: () => clock.ms,
      roundFor: (present, setup, timing) {
        rig.presentIds = present;
        rig.setup = setup;
        rig.timing = timing;
        return ChoiceRound(server: server, players: present, setup: setup, timing: timing);
      },
      listsChoices: listsChoices,
    ),
  );
  rig = _Rig(server, night, clock, controller);
  addTearDown(() async {
    controller.cancel();
    await server.dispose();
  });
  return rig;
}

/// Gives [id] [saves] saves, so the player holds that many save bonuses in Bolts.
void _fund(CityNight night, String id, int saves) {
  for (var i = 0; i < saves; i++) {
    night.saveBolts(id);
  }
}

/// Picks and locks [cardId] x [count] for [id], then closes the round.
Future<List<StopReveal>> _closeWith(_Rig rig, Map<String, (String, int)> picks) {
  for (final entry in picks.entries) {
    rig.controller.round!.pick(entry.key, pickId: entry.value.$1, count: entry.value.$2, locked: true);
  }
  rig.controller.round!.close();
  return rig.controller.result;
}

void main() {
  test('three present and one absent: the round holds only the present, the absent one saves at once', () async {
    final rig = await _rig(absent: {'d'});
    rig.controller.start();

    expect(rig.presentIds, ['a', 'b', 'c']);
    expect(rig.controller.round!.players, ['a', 'b', 'c']);
    expect(rig.night.bolts('d'), rig.night.rules.saveBonus);
    expect(rig.night.bolts('a'), 0);
    expect(rig.setup!.defaultId, stopSaveId);
    expect(rig.timing!.duration, stopDuration);
    expect(rig.timing!.grace, stopGrace);
  });

  test('each player gets the cards of stopCards for their own Bolts, cap, tiles left and gate', () async {
    final rig = await _rig();
    _fund(rig.night, 'b', 3);
    rig.controller.start();
    final rules = rig.night.rules;

    for (final id in _seats) {
      expect(
        rig.setup!.cardsFor(id).map((c) => (c.id, c.enabled, c.maxCount)).toList(),
        stopCards(
          bolts: rig.night.bolts(id),
          tileCost: rules.tileCost,
          buildCap: rules.buildCap,
          tilesLeft: rig.night.tilesLeft(id),
          nextTileGated: false,
        ).map((c) => (c.id, c.enabled, c.maxCount)).toList(),
      );
    }
    final b = rig.setup!.cardsFor('b').first;
    expect(b.enabled, isTrue);
    expect(b.maxCount, (rig.night.bolts('b') ~/ rules.tileCost).clamp(1, rules.buildCap));
    expect(rig.setup!.cardsFor('a').first.enabled, isFalse);
  });

  test('Build 2 locked pays 2 tiles of Bolts, adds 2 built tiles and moves the token', () async {
    final rig = await _rig();
    _fund(rig.night, 'a', 3);
    final cost = rig.night.rules.tileCost;
    final before = rig.night.bolts('a');
    rig.controller.start();

    final reveals = await _closeWith(rig, {'a': (stopBuildId, 2)});

    expect(rig.night.bolts('a'), before - 2 * cost);
    expect(rig.night.tilesBuilt('a'), 2);
    expect(rig.night.tokenOf('a')!.tilePosition, 1);
    expect(reveals.first, const StopReveal(playerId: 'a', builds: 2, saved: false, byDefault: false));
  });

  test('a new pick before the end changes the outcome, and so does an unlock', () async {
    final rig = await _rig();
    _fund(rig.night, 'a', 3);
    rig.controller.start();
    final round = rig.controller.round!;

    round.pick('a', pickId: stopBuildId, count: 2, locked: true);
    expect(rig.controller.lockedIds, {'a'});
    round.pick('a', pickId: stopBuildId);
    expect(rig.controller.lockedIds, isEmpty);
    round.pick('a', pickId: stopSaveId, locked: true);
    round.close();
    final reveals = await rig.controller.result;

    expect(reveals.first, const StopReveal(playerId: 'a', builds: 0, saved: true, byDefault: false));
    expect(rig.night.tilesBuilt('a'), 0);
  });

  test('a player who picks nothing gets Save by default', () async {
    final rig = await _rig();
    rig.controller.start();
    final bolts = rig.night.bolts('a');

    rig.controller.round!.close();
    final reveals = await rig.controller.result;

    expect(reveals[0], const StopReveal(playerId: 'a', builds: 0, saved: true, byDefault: true));
    expect(rig.night.bolts('a'), bolts + rig.night.rules.saveBonus);
  });

  test('gateWinner is the gate winner while the pick is open and after it closes, and null before it', () async {
    final rig = await _rig(placed: true, gateRound: true);
    expect(rig.controller.gateWinner, isNull, reason: 'there is no pick before the stop starts');

    rig.controller.start();
    expect(rig.controller.isGatePick, isTrue);
    expect(rig.controller.gateWinner, 'a');

    rig.controller.round!.close();
    await Future<void>.delayed(Duration.zero);
    expect(rig.controller.isGatePick, isFalse);
    expect(rig.controller.gatePicker, isNull);
    expect(rig.controller.gateWinner, 'a', reason: 'the winner is kept once the pick has closed');
    rig.controller.cancel();
  });

  test('gateWinner is null when the stop has no gate pick', () async {
    final rig = await _rig();
    rig.controller.start();

    expect(rig.controller.isGatePick, isFalse);
    expect(rig.controller.gateWinner, isNull);
    rig.controller.cancel();
  });

  testWidgets(
    'an away phone holds its seat to the deadline: nothing is locked before the grace ends, on a fake clock',
    (tester) async {
      final rig = (await tester.runAsync(_rig))!;
      rig.controller.start();

      await _advance(tester, rig.clock, stopGrace.inMilliseconds - _pastDeadlineMs);
      expect(rig.controller.lockedIds, isEmpty, reason: 'the grace equals the stop, so no seat is defaulted early');
      expect(rig.controller.isRunning, isTrue);
      rig.controller.cancel();
    },
  );

  testWidgets('the round closes at stopDuration on a fake clock and every seat gets the default', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();

    await _advance(tester, rig.clock, stopDuration.inMilliseconds - _pastDeadlineMs);
    expect(rig.controller.isRunning, isTrue);
    await _advance(tester, rig.clock, 2 * _pastDeadlineMs);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;

    expect(rig.controller.isRunning, isFalse);
    expect(reveals.map((r) => r.playerId), _seats);
    expect(reveals.every((r) => r.saved && r.byDefault), isTrue);
  });

  test('every seat absent: one default reveal per seat and no round is built', () async {
    final rig = await _rig(absent: _seats.toSet());
    rig.controller.start();
    final reveals = await rig.controller.result;

    expect(reveals, [for (final id in _seats) StopReveal(playerId: id, builds: 0, saved: true, byDefault: true)]);
    expect(rig.setup, isNull);
    expect(rig.controller.round, isNull);
    expect(rig.controller.isRunning, isFalse);
  });

  test('changes is done after a normal finish', () async {
    final rig = await _rig();
    var isDone = false;
    rig.controller.changes.listen((_) {}, onDone: () => isDone = true);
    rig.controller.start();

    rig.controller.round!.close();
    await rig.controller.result;
    await Future<void>.delayed(Duration.zero);

    expect(isDone, isTrue);
  });

  test('changes is done after cancel, also when the stop already finished', () async {
    final rig = await _rig();
    var doneCount = 0;
    rig.controller.changes.listen((_) {}, onDone: () => doneCount++);
    rig.controller.start();
    rig.controller.cancel();
    await Future<void>.delayed(Duration.zero);
    expect(doneCount, 1);

    final finished = await _rig();
    var isFinishedDone = false;
    finished.controller.start();
    finished.controller.round!.close();
    await finished.controller.result;
    finished.controller.changes.listen((_) {}, onDone: () => isFinishedDone = true);
    finished.controller.cancel();
    await Future<void>.delayed(Duration.zero);
    expect(isFinishedDone, isTrue);
  });

  test(
    'Build on a gated next tile is Open gate: one tile of Bolts is spent, the gate opens, no tile is laid',
    () async {
      final rig = await _rig();
      _fund(rig.night, 'a', 3);
      final road = rig.night.tokenOf('a')!.roadId;
      rig.night.board.placeGate(Gate(roadId: road, tileIndex: 0, kind: GateKind.brokenBridge));
      final bolts = rig.night.bolts('a');
      rig.controller.start();

      final reveals = await _closeWith(rig, {'a': (stopBuildId, 1)});

      expect(
        reveals.first,
        const StopReveal(playerId: 'a', builds: 0, saved: false, byDefault: false, openedGate: true),
      );
      expect(rig.night.bolts('a'), bolts - rig.night.rules.tileCost);
      expect(rig.night.tilesBuilt('a'), 0);
      expect(rig.night.board.gateOpen, isTrue);
    },
  );

  test('a Build the player can no longer afford falls back to Save', () async {
    final rig = await _rig();
    _fund(rig.night, 'a', 3);
    rig.controller.start();
    rig.controller.round!.pick('a', pickId: stopBuildId, count: 2, locked: true);
    rig.night.spend('a', rig.night.bolts('a'));

    rig.controller.round!.close();
    final reveals = await rig.controller.result;

    expect(reveals.first, const StopReveal(playerId: 'a', builds: 0, saved: true, byDefault: false));
    expect(rig.night.bolts('a'), rig.night.rules.saveBonus);
  });

  test('results come once at the close, in seat order, one reveal per seat, absent ones saved', () async {
    final rig = await _rig(absent: {'b'});
    _fund(rig.night, 'c', 3);
    rig.controller.start();
    var calls = 0;
    unawaited(rig.controller.result.then((_) => calls++));

    expect(rig.night.bolts('a'), 0);
    final reveals = await _closeWith(rig, {'c': (stopBuildId, 1)});
    rig.controller.round!.close();
    await Future<void>.delayed(Duration.zero);

    expect(reveals.map((r) => r.playerId), _seats);
    expect(reveals[1], const StopReveal(playerId: 'b', builds: 0, saved: true, byDefault: true));
    expect(reveals[2].builds, 1);
    expect(rig.night.bolts('b'), rig.night.rules.saveBonus);
    expect(rig.night.bolts('a'), rig.night.rules.saveBonus);
    expect(calls, 1);
    expect(rig.controller.isRunning, isFalse);
  });

  test('the stop lasts stopDuration on the injected clock and secondsLeft never goes below 0', () async {
    final rig = await _rig();
    rig.controller.start();

    expect(rig.controller.secondsLeft, stopDuration.inSeconds);
    rig.clock.ms += 12000;
    expect(rig.controller.secondsLeft, stopDuration.inSeconds - 12);
    rig.clock.ms += stopDuration.inMilliseconds;
    expect(rig.controller.secondsLeft, 0);
  });

  test('cancel closes without applying and without a result', () async {
    final rig = await _rig();
    _fund(rig.night, 'a', 3);
    final bolts = rig.night.bolts('a');
    rig.controller.start();
    rig.controller.round!.pick('a', pickId: stopBuildId, count: 2, locked: true);

    rig.controller.cancel();

    expect(rig.controller.isRunning, isFalse);
    expect(rig.night.bolts('a'), bolts);
    expect(rig.night.tilesBuilt('a'), 0);
  });

  test('pause and resume move the end time by the time paused', () async {
    final rig = await _rig();
    rig.controller.start();
    rig.clock.ms += _pauseAtMs;

    rig.controller.pause();
    rig.clock.ms += _pausedForMs;
    expect(rig.controller.round!.isPaused, isTrue);
    expect(rig.controller.secondsLeft, stopDuration.inSeconds - _pauseAtMs ~/ 1000);
    rig.controller.resume();

    expect(rig.controller.round!.isPaused, isFalse);
    expect(rig.controller.secondsLeft, stopDuration.inSeconds - _pauseAtMs ~/ 1000);
    rig.clock.ms += 1000;
    expect(rig.controller.secondsLeft, stopDuration.inSeconds - _pauseAtMs ~/ 1000 - 1);
  });

  test('pause then resume with no read between leaves secondsLeft where it was', () async {
    final rig = await _rig();
    rig.controller.start();
    rig.clock.ms += _pauseAtMs;

    rig.controller.pause();
    rig.clock.ms += _pausedForMs;
    rig.controller.resume();

    expect(rig.controller.secondsLeft, stopDuration.inSeconds - _pauseAtMs ~/ 1000);
  });

  group('Roadworks at a stop', () {
    test('the last place is offered Roadworks as the third card, and the others are not', () async {
      final rig = await _rig();
      rig.night.applyRound(const StubRoundPlacing());
      rig.controller.start();

      expect(rig.setup!.cardsFor('d').map((c) => c.id).toList(), [stopBuildId, stopSaveId, stopRoadworksId]);
      expect(rig.setup!.cardsFor('a').map((c) => c.id).toList(), [stopBuildId, stopSaveId]);
    });

    test('a seat whose phone does not list the choices is not offered Roadworks', () async {
      final rig = await _rig(listsChoices: (id) => id != 'd');
      rig.night.applyRound(const StubRoundPlacing());
      rig.controller.start();

      expect(rig.setup!.cardsFor('d').map((c) => c.id).toList(), [stopBuildId, stopSaveId]);
    });

    test(
      'picking Roadworks builds the next tile for no Bolts, gives no Save bonus and reveals the road crew',
      () async {
        final rig = await _rig();
        rig.night.applyRound(const StubRoundPlacing());
        final bolts = rig.night.bolts('d');
        rig.controller.start();

        final reveals = await _closeWith(rig, {'d': (stopRoadworksId, 1)});

        expect(reveals[3], const StopReveal(playerId: 'd', builds: 1, saved: false, byDefault: false, roadCrew: true));
        expect(rig.night.bolts('d'), bolts);
        expect(rig.night.tilesBuilt('d'), 1);
      },
    );

    test('a Roadworks pick the player is no longer offered at the close falls back to Save', () async {
      final rig = await _rig();
      rig.night.applyRound(const StubRoundPlacing());
      final bolts = rig.night.bolts('d');
      rig.controller.start();
      rig.controller.round!.pick('d', pickId: stopRoadworksId, locked: true);
      rig.night.board.placeGate(
        Gate(roadId: rig.night.tokenOf('d')!.roadId, tileIndex: 0, kind: GateKind.brokenBridge),
      );

      rig.controller.round!.close();
      final reveals = await rig.controller.result;

      expect(reveals[3], const StopReveal(playerId: 'd', builds: 0, saved: true, byDefault: false));
      expect(rig.night.bolts('d'), bolts + rig.night.rules.saveBonus);
      expect(rig.night.tilesBuilt('d'), 0);
    });
  });

  group('StopRounds.listsChoices', () {
    ChoiceRound noRound(List<String> present, ChoiceRoundSetup setup, ChoiceTiming timing) =>
        throw UnimplementedError('no round is built in this test');

    test('built without listsChoices, every id is answered true', () {
      final rounds = StopRounds(nowMs: () => 0, roundFor: noRound);
      expect(rounds.listsChoices('a'), isTrue);
      expect(rounds.listsChoices('zz'), isTrue);
      expect(rounds.listsChoices(''), isTrue);
    });

    test('built with a rule, each id is answered as the rule gives it', () {
      final rounds = StopRounds(nowMs: () => 0, roundFor: noRound, listsChoices: (id) => id == 'a');
      expect(rounds.listsChoices('a'), isTrue);
      expect(rounds.listsChoices('b'), isFalse);
    });
  });
}
