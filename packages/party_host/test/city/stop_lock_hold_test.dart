import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';

const _seats = ['a', 'b', 'c', 'd'];

/// How far a fake-clock test steps past a moment, in ms, so a timer due at it has fired.
const _pastMs = 2;

/// How far before a moment a fake-clock test checks that nothing has happened yet, in ms.
const _beforeMs = 2;

/// The hold in ms, from the controller's constant.
final _holdMs = lockInHold.inMilliseconds;

/// The grace a test rig gives an away seat when it wants a default applied before the deadline, in ms.
const _shortGraceMs = 5000;

final class _Clock {
  int ms = 1000;
}

final class _Rig {
  _Rig(this.clock, this.controller);

  final _Clock clock;
  final StopController controller;
}

/// Moves the fake timers and the injected clock on by [ms] together, after the round's pending changes are delivered
/// (the controller hears them in a microtask, and must read the clock before it moves).
Future<void> _advance(WidgetTester tester, _Clock clock, int ms) async {
  await tester.pump();
  clock.ms += ms;
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

/// A started host with no phones (every seat is away, none connected), a night of [_seats] and a stop controller whose
/// away grace is [graceMs] (the stop's own grace by default).
Future<_Rig> _rig({int? graceMs, bool gateRound = false}) async {
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await server.start();
  final night = CityNight.start(playerIds: _seats);
  if (gateRound) night.applyRound(const StubRoundPlacing());
  final clock = _Clock();
  final controller = StopController(
    night: night,
    seatIds: _seats,
    roundNumber: gateRound ? night.rules.gateGame : 1,
    rounds: StopRounds(
      nowMs: () => clock.ms,
      roundFor: (present, setup, timing) => ChoiceRound(
        server: server,
        players: present,
        setup: setup,
        timing: ChoiceTiming(
          duration: timing.duration,
          grace: graceMs == null ? timing.grace : Duration(milliseconds: graceMs),
          nowMs: timing.nowMs,
        ),
      ),
    ),
  );
  addTearDown(() async {
    controller.cancel();
    await server.dispose();
  });
  return _Rig(clock, controller);
}

void _lock(_Rig rig, Iterable<String> ids) {
  for (final id in ids) {
    rig.controller.round!.pick(id, pickId: stopSaveId, locked: true);
  }
}

void main() {
  testWidgets('every seat locked: the round closes one hold (5 s) after the last lock, not at 30 s', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, _seats);

    await _advance(tester, rig.clock, _holdMs - _beforeMs);
    expect(rig.controller.isRunning, isTrue, reason: 'the hold is not over yet');
    await _advance(tester, rig.clock, _beforeMs + _pastMs);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;

    expect(rig.controller.isRunning, isFalse, reason: 'the stop closed at the hold, far before stopDuration');
    expect(reveals.every((r) => !r.byDefault), isTrue, reason: 'every seat locked its own pick');
  });

  testWidgets('an unlock at 1 s cancels the hold and a relock restarts the full hold', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, _seats);

    await _advance(tester, rig.clock, 1000);
    rig.controller.round!.pick('b', pickId: stopSaveId);
    await _advance(tester, rig.clock, 5000);
    expect(rig.controller.isRunning, isTrue, reason: 'an unlocked seat stops the hold');

    _lock(rig, ['b']);
    await _advance(tester, rig.clock, _holdMs - _beforeMs);
    expect(rig.controller.isRunning, isTrue, reason: 'the relock starts the whole hold again');
    await _advance(tester, rig.clock, _beforeMs + _pastMs);
    await tester.runAsync(() => rig.controller.result);
    expect(rig.controller.isRunning, isFalse);
  });

  testWidgets('a pause inside the hold freezes it and resume gives its time back', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, _seats);

    await _advance(tester, rig.clock, 1000);
    rig.controller.pause();
    await _advance(tester, rig.clock, 10000);
    expect(rig.controller.isRunning, isTrue, reason: 'a paused hold does not run');

    rig.controller.resume();
    await _advance(tester, rig.clock, _holdMs - 1000 - _beforeMs);
    expect(rig.controller.isRunning, isTrue, reason: 'the second already held is not held again');
    await _advance(tester, rig.clock, _beforeMs + _pastMs);
    await tester.runAsync(() => rig.controller.result);
    expect(rig.controller.isRunning, isFalse);
  });

  testWidgets('a lock made during a pause starts its full hold at the resume', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, ['a', 'b', 'c']);
    rig.controller.pause();
    _lock(rig, ['d']);
    await _advance(tester, rig.clock, 10000);
    expect(rig.controller.isRunning, isTrue);

    rig.controller.resume();
    await _advance(tester, rig.clock, _holdMs - _beforeMs);
    expect(rig.controller.isRunning, isTrue);
    await _advance(tester, rig.clock, _beforeMs + _pastMs);
    await tester.runAsync(() => rig.controller.result);
    expect(rig.controller.isRunning, isFalse);
  });

  testWidgets('an away seat that has not locked is not locked: one seat holds the stop to its 30 s deadline', (
    tester,
  ) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, ['a', 'b', 'c']);

    await _advance(tester, rig.clock, stopDuration.inMilliseconds - _beforeMs);
    expect(rig.controller.isRunning, isTrue, reason: 'seat d is away inside its grace, so not all are locked');
    await _advance(tester, rig.clock, _beforeMs + _pastMs);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;
    expect(reveals.singleWhere((r) => r.playerId == 'd').byDefault, isTrue, reason: 'the deadline defaulted d');
  });

  testWidgets('the host seat undoing its lock cancels the hold', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, _seats);

    await _advance(tester, rig.clock, 1000);
    rig.controller.round!.pick('a');
    await _advance(tester, rig.clock, 5000);
    expect(rig.controller.isRunning, isTrue, reason: 'the undo took seat a out of the locked set');
    expect(rig.controller.lockedIds, {'b', 'c', 'd'});
    rig.controller.cancel();
  });

  testWidgets('a late change with one seat unlocked holds to the deadline', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, ['a', 'b', 'c']);

    await _advance(tester, rig.clock, 20000);
    rig.controller.round!.pick('c', pickId: stopBuildId, locked: true);
    await _advance(tester, rig.clock, stopDuration.inMilliseconds - 20000 - _beforeMs);
    expect(rig.controller.isRunning, isTrue, reason: 'a change that leaves d unlocked starts no hold');
    await _advance(tester, rig.clock, _beforeMs + _pastMs);
    await tester.runAsync(() => rig.controller.result);
    expect(rig.controller.isRunning, isFalse);
  });

  testWidgets('a hold that meets the stop deadline closes the stop once', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    var changes = 0;
    var isClosedSeen = false;
    rig.controller.changes.listen((_) {
      changes++;
      isClosedSeen = !rig.controller.isRunning;
    });
    await _advance(tester, rig.clock, stopDuration.inMilliseconds - _holdMs ~/ 2);
    _lock(rig, _seats);
    await tester.pump();
    final before = changes;

    await _advance(tester, rig.clock, _holdMs ~/ 2 + _pastMs);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;
    await _advance(tester, rig.clock, 2 * _holdMs);

    expect(reveals, hasLength(_seats.length), reason: 'one reveal per seat');
    expect(isClosedSeen, isTrue);
    expect(changes - before, 1, reason: 'the close is announced once: the deadline, and not the hold after it');
  });

  testWidgets('a seat with its default applied counts as locked: the others lock and the hold follows', (tester) async {
    final rig = (await tester.runAsync(() => _rig(graceMs: _shortGraceMs)))!;
    rig.controller.start();
    _lock(rig, ['a', 'b', 'c']);

    await _advance(tester, rig.clock, _shortGraceMs + _holdMs - _beforeMs);
    expect(rig.controller.lockedIds, contains('d'), reason: 'the grace ended and d got its default');
    expect(rig.controller.isRunning, isTrue, reason: 'the hold counts from the default');
    await _advance(tester, rig.clock, _beforeMs + _pastMs);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;
    expect(reveals.singleWhere((r) => r.playerId == 'd').byDefault, isTrue);
  });

  testWidgets('the gate pick has one picker and does not use the hold', (tester) async {
    final rig = (await tester.runAsync(() => _rig(gateRound: true)))!;
    rig.controller.start();
    expect(rig.controller.isGatePick, isTrue);
    rig.controller.round!.pick('a', pickId: '${gateCardPrefix}b', locked: true);

    await _advance(tester, rig.clock, _holdMs + 1000);
    expect(rig.controller.isGatePick, isTrue, reason: 'the winner locked, and the pick round still waits for its end');
    rig.controller.cancel();
  });

  testWidgets('cancel during the hold leaves no timer and no result', (tester) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, _seats);
    await _advance(tester, rig.clock, 1000);

    var changes = 0;
    rig.controller.changes.listen((_) => changes++);
    rig.controller.cancel();
    await tester.pump();
    final afterCancel = changes;

    await _advance(tester, rig.clock, 2 * _holdMs);
    expect(changes, afterCancel, reason: 'a timer left by cancel would announce a close nobody asked for');
    expect(rig.controller.isRunning, isFalse);
  });

  testWidgets('an unlock during a pause that holds a locked round is seen at the resume: no close at the hold end', (
    tester,
  ) async {
    final rig = (await tester.runAsync(_rig))!;
    rig.controller.start();
    _lock(rig, _seats);
    await _advance(tester, rig.clock, 1000);

    rig.controller.pause();
    rig.controller.round!.pick('b');
    await _advance(tester, rig.clock, 5000);
    rig.controller.resume();
    await _advance(tester, rig.clock, 2000);
    expect(rig.controller.isRunning, isTrue, reason: 'seat b is unlocked, so no hold runs');
    rig.controller.cancel();
  });
}
