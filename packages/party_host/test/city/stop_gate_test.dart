import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/text/shop_text.dart';

const _seats = ['a', 'b', 'c', 'd'];

/// The fake-clock reading a test starts at, in ms.
const _startMs = 1000;

/// How long a test stays paused, in ms.
const _pausedForMs = 5000;

/// How long into the pick a test pauses, in ms.
const _pauseAtMs = 3000;

/// How far past a deadline a test moves the clock, in ms.
const _pastDeadlineMs = 1;

final class _Clock {
  int ms = _startMs;
}

/// Moves the fake timers and the injected clock on by [ms] together.
Future<void> _advance(WidgetTester tester, _Clock clock, int ms) async {
  clock.ms += ms;
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

/// One round the rig built: who was in it and how it was set up and timed.
typedef _Built = ({List<String> presentIds, ChoiceRoundSetup setup, ChoiceTiming timing, ChoiceRound round});

final class _Rig {
  _Rig(this.server, this.night, this.clock, this.controller, this.built);

  final HostServer server;
  final CityNight night;
  final _Clock clock;
  final StopController controller;
  final List<_Built> built;
}

/// Lets the round's change stream deliver, so the controller sees a closed round.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

/// A started host, a night of [_seats] where 'a' won the last round (place 1 alone) unless [placed] is false, and a
/// stop controller at round [roundNumber].
Future<_Rig> _rig({
  int? roundNumber,
  bool placed = true,
  bool kids = false,
  bool Function(String) listsChoices = _seesAll,
  Map<String, String>? names,
}) async {
  final link = InProcessListener();
  final server = HostServer(hostId: 'host-1', hostName: 'Test TV', appVersion: 'test', listeners: [link]);
  await server.start();
  final night = CityNight.start(playerIds: _seats, kids: kids);
  if (placed) night.applyRound(const StubRoundPlacing());
  final clock = _Clock();
  final built = <_Built>[];
  final controller = StopController(
    night: night,
    seatIds: _seats,
    roundNumber: roundNumber ?? night.rules.gateGame,
    rounds: StopRounds(
      nowMs: () => clock.ms,
      listsChoices: listsChoices,
      nameOf: (id) => names?[id] ?? id,
      roundFor: (present, setup, timing) {
        final round = ChoiceRound(server: server, players: present, setup: setup, timing: timing);
        built.add((presentIds: present, setup: setup, timing: timing, round: round));
        return round;
      },
    ),
  );
  addTearDown(() async {
    controller.cancel();
    await server.dispose();
  });
  return _Rig(server, night, clock, controller, built);
}

bool _seesAll(String _) => true;

/// Gives [id] saves until the player holds at least a tile's Bolts.
void _fundTile(CityNight night, String id) {
  while (night.bolts(id) < night.rules.tileCost) {
    night.saveBolts(id);
  }
}

/// 'a' picks [cardId] and locks; the pick round closes and the build round starts.
Future<void> _pickAndClose(_Rig rig, String? cardId) async {
  final round = rig.controller.round!;
  if (cardId != null) round.pick('a', pickId: cardId, locked: true);
  round.close();
  await _settle();
}

void main() {
  test('the gate game with a sole winner on a new app starts a pick round for the winner alone', () async {
    final rig = await _rig(names: {'b': 'Bea'});
    rig.controller.start();

    expect(rig.built.length, 1);
    final first = rig.built.single;
    expect(first.presentIds, ['a']);
    expect(first.setup.title, ShopText.gatePickTitle);
    expect(first.setup.defaultId, isNull);
    expect(first.timing.duration, gatePickDuration);
    expect(first.round.cardsFor('a').map((c) => c.id), ['gate:b', 'gate:c', 'gate:d']);
    expect(first.round.cardsFor('a').first.title, 'Bea');
    expect(rig.controller.secondsLeft, gatePickDuration.inSeconds);
  });

  test('a pick of a rival places the gate on that rival next tile, then every seat gets the build round', () async {
    final rig = await _rig();
    rig.controller.start();
    await _pickAndClose(rig, 'gate:c');

    final road = rig.night.tokenOf('c')!.roadId;
    expect(rig.night.board.gate!.roadId, road);
    expect(rig.night.board.gate!.tileIndex, rig.night.tilesBuilt('c'));
    expect(rig.built.length, 2);
    expect(rig.built.last.presentIds, _seats);
    expect(rig.built.last.setup.title, ShopText.title);
    expect(rig.built.last.timing.duration, stopDuration);
    expect(rig.controller.round, same(rig.built.last.round));
    expect(rig.controller.secondsLeft, stopDuration.inSeconds);
    expect(rig.controller.isRunning, isTrue);
    final cards = rig.built.last.round.cardsFor('c');
    expect(cards.map((c) => c.id), containsAll([stopBuildId, stopSaveId]));
    expect(cards.firstWhere((c) => c.id == stopBuildId).title, ShopText.openGate);
    expect(rig.built.last.round.cardsFor('b').firstWhere((c) => c.id == stopBuildId).title, ShopText.build);
  });

  testWidgets('no pick before the time is up places no gate and the build round still starts', (tester) async {
    final rig = await tester.runAsync(_rig);
    if (rig == null) fail('no rig');
    rig.controller.start();
    await _advance(tester, rig.clock, gatePickDuration.inMilliseconds - _pastDeadlineMs);
    expect(rig.built.length, 1);
    await _advance(tester, rig.clock, 2 * _pastDeadlineMs);

    expect(rig.night.board.gate, isNull);
    expect(rig.built.length, 2);
    expect(rig.built.last.setup.title, ShopText.title);
    expect(rig.built.last.presentIds, _seats);
    rig.controller.cancel();
    await tester.pump();
  });

  test('a winner on an old app gets no pick round and no gate, the build round starts at once', () async {
    final control = await _rig();
    control.controller.start();
    expect(control.built.first.setup.title, ShopText.gatePickTitle);

    final rig = await _rig(listsChoices: (id) => id != 'a');
    rig.controller.start();

    expect(rig.built.length, 1);
    expect(rig.built.single.setup.title, ShopText.title);
    expect(rig.built.single.presentIds, _seats);
    expect(rig.night.board.gate, isNull);
  });

  test('no pick round in another round than the gate game', () async {
    final control = await _rig();
    control.controller.start();
    expect(control.built.first.setup.title, ShopText.gatePickTitle);

    final rig = await _rig(roundNumber: 2);
    rig.controller.start();

    expect(rig.built.single.setup.title, ShopText.title);
  });

  test('no pick round when a gate is already placed', () async {
    final control = await _rig();
    control.controller.start();
    expect(control.built.first.setup.title, ShopText.gatePickTitle);

    final rig = await _rig();
    rig.night.board.placeGate(Gate(roadId: rig.night.tokenOf('b')!.roadId, tileIndex: 1, kind: GateKind.brokenBridge));
    rig.controller.start();

    expect(rig.built.single.setup.title, ShopText.title);
  });

  test('no pick round on a kids night', () async {
    final control = await _rig();
    control.controller.start();
    expect(control.built.first.setup.title, ShopText.gatePickTitle);

    final rig = await _rig(kids: true, roundNumber: control.night.rules.gateGame);
    rig.controller.start();

    expect(rig.built.single.setup.title, ShopText.title);
  });

  test('no pick round when two players share place 1', () async {
    final control = await _rig();
    control.controller.start();
    expect(control.built.first.setup.title, ShopText.gatePickTitle);

    final rig = await _rig(placed: false);
    rig.night.applyRound(const StubRoundPlacing(), teamWinners: {'a', 'b'});
    rig.controller.start();

    expect(rig.built.single.setup.title, ShopText.title);
  });

  test('pause and resume work during the pick: the round pauses and the deadline moves', () async {
    final rig = await _rig();
    rig.controller.start();
    rig.clock.ms += _pauseAtMs;

    rig.controller.pause();
    rig.clock.ms += _pausedForMs;
    expect(rig.controller.round!.isPaused, isTrue);
    expect(rig.controller.secondsLeft, gatePickDuration.inSeconds - _pauseAtMs ~/ Duration.millisecondsPerSecond);
    rig.controller.resume();

    expect(rig.controller.round!.isPaused, isFalse);
    expect(rig.controller.secondsLeft, gatePickDuration.inSeconds - _pauseAtMs ~/ Duration.millisecondsPerSecond);
  });

  test('cancel during the pick closes cleanly: no gate, no second round, no result', () async {
    final rig = await _rig();
    rig.controller.start();
    rig.controller.round!.pick('a', pickId: 'gate:b', locked: true);

    rig.controller.cancel();
    await _settle();

    expect(rig.controller.isRunning, isFalse);
    expect(rig.night.board.gate, isNull);
    expect(rig.built.length, 1);
  });

  test('the result completes only when the build round closes, with one reveal per seat', () async {
    final rig = await _rig();
    var isDone = false;
    unawaited(rig.controller.result.then((_) => isDone = true));
    rig.controller.start();
    await _pickAndClose(rig, 'gate:b');

    expect(isDone, isFalse);
    rig.controller.round!.close();
    final reveals = await rig.controller.result;

    expect(reveals.map((r) => r.playerId), _seats);
    expect(isDone, isTrue);
  });

  test('opening a gate with a tile of Bolts spends them, opens the gate and lays no tile', () async {
    final rig = await _rig(roundNumber: 1);
    rig.night.board.placeGate(Gate(roadId: rig.night.tokenOf('b')!.roadId, tileIndex: 0, kind: GateKind.brokenBridge));
    _fundTile(rig.night, 'b');
    final before = rig.night.bolts('b');
    rig.controller.start();
    rig.controller.round!.pick('b', pickId: stopBuildId, locked: true);
    rig.controller.round!.close();
    final reveals = await rig.controller.result;

    expect(reveals[1], const StopReveal(playerId: 'b', builds: 0, saved: false, byDefault: false, openedGate: true));
    expect(rig.night.bolts('b'), before - rig.night.rules.tileCost);
    expect(rig.night.board.gateOpen, isTrue);
    expect(rig.night.tilesBuilt('b'), 0);
  });

  test('a player short of Bolts keeps them and the gate stays closed', () async {
    final rig = await _rig(roundNumber: 1, placed: false);
    rig.night.board.placeGate(Gate(roadId: rig.night.tokenOf('b')!.roadId, tileIndex: 0, kind: GateKind.brokenBridge));
    rig.controller.start();
    rig.controller.round!.pick('b', pickId: stopBuildId, locked: true);
    rig.controller.round!.close();
    await rig.controller.result;

    expect(rig.night.bolts('b'), rig.night.rules.saveBonus);
    expect(rig.night.board.gateOpen, isFalse);
  });
}
