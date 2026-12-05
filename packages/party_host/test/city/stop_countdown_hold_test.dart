import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:protocol/protocol.dart' show Capability, ChoicePickMessage, ChoicesMessage;

/// The tests of the stop's 5 s hold ("Building in 5..1"), its restart rule and what the phones are told.
///
/// The rig is the one of `stop_lock_hold_test.dart` (a real [HostServer] on an [InProcessListener], an injected clock
/// that the timers' `tester.pump` moves together with it) with real [ControllerClient] phones on the same link. The
/// phones record every [ChoicesMessage] they get, so `endsInMs` is read from what a phone was really sent, and the
/// resends are counted per phone and per event.
const _seats = ['a', 'b', 'c', 'd'];

/// How far a fake-clock test steps past a moment, in ms, so a timer due at it has fired.
const _pastMs = 2;

/// How far before a moment a fake-clock test checks that nothing has happened yet, in ms.
const _beforeMs = 2;

/// What a time may be off by between the controller's clock and the round's, in ms.
const _slackMs = 2;

/// The hold in ms. A literal on purpose: the tests state the approved behavior and do not read it from the code.
const _holdMs = 5000;

/// The stop's length in ms.
final _stopMs = stopDuration.inMilliseconds;

/// The away grace a test gives a dropped seat when it wants a default before the deadline, in ms.
const _shortGraceMs = 5000;

/// The most steps of zero time a test waits for something in flight to arrive.
const _settleSteps = 60;

final class _Clock {
  int ms = 1000;
}

/// A phone on the host's link: its client and every [ChoicesMessage] it was sent, oldest first.
final class _Phone {
  _Phone(this.id, this.client);

  final String id;
  final ControllerClient client;
  final offers = <ChoicesMessage>[];
  final subs = <StreamSubscription<ChoicesMessage>>[];
}

final class _Rig {
  _Rig({required this.clock, required this.controller, required this.server, required this.link, required this.night});

  final _Clock clock;
  final StopController controller;
  final HostServer server;
  final InProcessListener link;
  final CityNight night;
  final phones = <String, _Phone>{};

  ChoiceRound get round => controller.round!;
}

final _open = <_Rig>[];

/// Closes every rig of a test, so no timer is left running (a widget test fails on one).
Future<void> _closeAll(WidgetTester tester) async {
  final rigs = _open.toList();
  _open.clear();
  for (final rig in rigs) {
    rig.controller.cancel();
    await tester.runAsync(() async {
      for (final phone in rig.phones.values) {
        for (final sub in phone.subs) {
          await sub.cancel();
        }
        await phone.client.dispose();
      }
      await rig.server.dispose();
    });
  }
  await tester.pump(const Duration(seconds: 1));
}

/// A widget test whose rigs are closed at its end, however it ends.
void _rigTest(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await _closeAll(tester);
    }
  });
}

/// Pumps zero time until [done] holds (or fails): what is in flight on the in-process link needs only microtasks, and
/// the injected clock does not move.
Future<void> _until(WidgetTester tester, bool Function() done, String what) async {
  for (var i = 0; i < _settleSteps && !done(); i++) {
    await tester.pump();
  }
  expect(done(), isTrue, reason: 'never reached: $what');
}

/// Lets the round's pending changes reach the controller and the phones' messages arrive.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

/// Starts the stop and lets the opening message reach every connected phone.
Future<void> _start(WidgetTester tester, _Rig rig) async {
  rig.controller.start();
  await _settle(tester);
}

/// Moves the fake timers and the injected clock on by [ms] together, after the round's pending changes are delivered
/// (the controller hears them in a microtask, and must read the clock before it moves).
Future<void> _advance(WidgetTester tester, _Clock clock, int ms) async {
  await tester.pump();
  clock.ms += ms;
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

bool _isPhoneConnected(_Rig rig, String id) => rig.server.snapshot.connected.any((c) => c.controllerId == id);

/// Connects (or reconnects) the phone of seat [id] and returns when the host lists it as connected.
Future<_Phone> _connect(WidgetTester tester, _Rig rig, String id) async {
  _Phone? existing = rig.phones[id];
  if (existing == null) {
    final client = ControllerClient(
      identity: ControllerIdentity(
        controllerId: id,
        name: 'Phone $id',
        platform: 'android',
        appVersion: 'test',
        capabilities: const [Capability.choices],
      ),
      connector: InProcessConnector(rig.link),
      heartbeatInterval: const Duration(milliseconds: 100),
      heartbeatTimeout: const Duration(minutes: 5),
      retryDelays: const [Duration(minutes: 30)],
    );
    existing = _Phone(id, client);
    existing.subs.add(client.choices.listen(existing.offers.add));
    rig.phones[id] = existing;
  }
  final phone = existing;
  final address = HostAddress.local(hostId: rig.server.hostId, name: rig.server.hostName);
  phone.client.connect(address, code: rig.server.pairingCode);
  await _until(tester, () => phone.client.snapshot.isConnected && _isPhoneConnected(rig, id), 'phone $id connected');
  await _settle(tester);
  return phone;
}

/// A started host with a night of [seats] (every seat funded, so Build can be picked), phones for the seats in
/// [phoneIds] (all seats by default) and a stop controller whose away grace is [graceMs] (the stop's own by default).
/// The stop is not started.
Future<_Rig> _rig(
  WidgetTester tester, {
  List<String> seats = _seats,
  List<String>? phoneIds,
  int? graceMs,
  bool gateRound = false,
}) async {
  final link = InProcessListener();
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [link],
    heartbeatInterval: const Duration(milliseconds: 100),
    heartbeatTimeout: const Duration(minutes: 5),
    capabilities: const [Capability.choices],
  );
  await tester.runAsync(server.start);
  final night = CityNight.start(playerIds: seats);
  night.applyRound(const StubRoundPlacing());
  final clock = _Clock();
  final controller = StopController(
    night: night,
    seatIds: seats,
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
  final rig = _Rig(clock: clock, controller: controller, server: server, link: link, night: night);
  _open.add(rig);
  for (final id in phoneIds ?? seats) {
    await _connect(tester, rig, id);
  }
  return rig;
}

/// Locks every seat of [ids] on the host side, as the host seat does (Save unless [pickId] says another card).
void _lock(_Rig rig, Iterable<String> ids, {String pickId = stopSaveId}) {
  for (final id in ids) {
    rig.round.pick(id, pickId: pickId, locked: true);
  }
}

/// Sends a pick of seat [id] from its phone, over the wire, and waits for the host to hear it.
Future<void> _wirePick(
  WidgetTester tester,
  _Rig rig,
  String id, {
  bool locked = true,
  String pickId = stopSaveId,
}) async {
  rig.phones[id]!.client.sendChoicePick(ChoicePickMessage(round: 1, pick: pickId, locked: locked));
  await _settle(tester);
}

/// How many [ChoicesMessage]s each phone has been sent so far.
Map<String, int> _counts(_Rig rig) => {for (final p in rig.phones.values) p.id: p.offers.length};

/// Expects that, since [before], exactly the phones in [got] were sent one message each (the last one carrying
/// [endsInMs] within the slack, when given) and every other phone none.
void _expectSent(_Rig rig, Map<String, int> before, {required Set<String> got, int? endsInMs, String why = ''}) {
  for (final phone in rig.phones.values) {
    final sent = phone.offers.length - (before[phone.id] ?? 0);
    if (got.contains(phone.id)) {
      expect(sent, 1, reason: '$why: phone ${phone.id} is sent exactly one message');
      if (endsInMs != null) {
        expect(phone.offers.last.endsInMs, closeTo(endsInMs, _slackMs), reason: '$why: phone ${phone.id} endsInMs');
      }
    } else {
      expect(sent, 0, reason: '$why: phone ${phone.id} is sent nothing');
    }
  }
}

/// Expects the stop to close [ms] after now: open [_beforeMs] before, closed [_pastMs] after.
Future<void> _expectClosesIn(WidgetTester tester, _Rig rig, int ms) async {
  await _advance(tester, rig.clock, ms - _beforeMs);
  expect(rig.controller.isRunning, isTrue, reason: 'the stop is still open $_beforeMs ms before its end');
  await _advance(tester, rig.clock, _beforeMs + _pastMs);
  await tester.runAsync(() => rig.controller.result);
  expect(rig.controller.isRunning, isFalse, reason: 'the stop is closed $_pastMs ms after its end');
}

void main() {
  _rigTest('all locked: the stop closes after 5 s, not 2 s', (tester) async {
    final rig = await _rig(tester);
    await _start(tester, rig);
    _lock(rig, _seats);
    await _settle(tester);
    expect(rig.controller.holdLeftMs, closeTo(_holdMs, _slackMs));
    expect(rig.controller.holdSecondsLeft, 5);

    await _advance(tester, rig.clock, 4900);
    expect(rig.controller.isRunning, isTrue, reason: 'at 4.9 s the hold is not over');
    expect(rig.controller.holdLeftMs, closeTo(100, _slackMs));
    expect(rig.controller.holdSecondsLeft, 1);
    await _advance(tester, rig.clock, 100 + _pastMs);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;

    expect(rig.controller.isRunning, isFalse, reason: 'closed at 5.0 s + 2 ms');
    expect(reveals.every((r) => !r.byDefault), isTrue, reason: 'every seat locked its own pick');
  });

  _rigTest(
    'hold never adds time: 3 s left on the stop clock when the last seat locks -> holdSecondsLeft 3 and the stop '
    'closes at the stop end',
    (tester) async {
      final rig = await _rig(tester);
      await _start(tester, rig);
      await _advance(tester, rig.clock, _stopMs - 3000);
      expect(rig.controller.secondsLeft, 3);
      final before = _counts(rig);

      _lock(rig, _seats);
      await _settle(tester);
      expect(rig.controller.holdSecondsLeft, 3);
      expect(rig.controller.holdLeftMs, closeTo(3000, _slackMs));
      _expectSent(rig, before, got: _seats.toSet(), endsInMs: 3000, why: 'hold start with 3 s left');

      await _expectClosesIn(tester, rig, 3000);
    },
  );

  _rigTest('hold length <= 0 starts no hold: the stop clock is at its end when the last seat locks', (tester) async {
    final rig = await _rig(tester);
    await _start(tester, rig);
    await tester.pump();
    final before = _counts(rig);
    rig.clock.ms += _stopMs;

    _lock(rig, _seats);
    await _settle(tester);
    expect(rig.controller.isRunning, isTrue, reason: 'the round has not closed yet, its end timer is still due');
    expect(rig.controller.holdLeftMs, isNull, reason: 'nothing is left to hold');
    expect(rig.controller.holdSecondsLeft, isNull);
    _expectSent(rig, before, got: {}, why: 'no hold, no countdown');

    await tester.pump(stopDuration);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;
    expect(reveals.every((r) => !r.byDefault), isTrue);
    expect(rig.controller.isRunning, isFalse);
  });

  _rigTest('solo night: one seat locks -> 5 s hold', (tester) async {
    final rig = await _rig(tester, seats: ['a']);
    await _start(tester, rig);
    _lock(rig, ['a']);
    await _settle(tester);
    expect(rig.controller.holdSecondsLeft, 5);
    expect(rig.controller.holdLeftMs, closeTo(_holdMs, _slackMs));

    await _expectClosesIn(tester, rig, _holdMs);
  });

  _rigTest('an undo at 2 s left drops the hold: holdLeftMs null, holdSecondsLeft null, secondsLeft is the stop clock '
      'again', (tester) async {
    final rig = await _rig(tester);
    await _start(tester, rig);
    _lock(rig, _seats);
    await _advance(tester, rig.clock, 3000);
    expect(rig.controller.holdSecondsLeft, 2);
    final before = _counts(rig);

    rig.round.pick('b', pickId: stopSaveId);
    await _settle(tester);

    expect(rig.controller.holdLeftMs, isNull);
    expect(rig.controller.holdSecondsLeft, isNull);
    expect(rig.controller.secondsLeft, 27, reason: 'the stop clock: 30 s minus the 3 s that passed');
    _expectSent(rig, before, got: _seats.toSet(), endsInMs: _stopMs - 3000, why: 'the drop gives the real time left');
    expect(rig.phones['b']!.offers.last.locked, isFalse);
    expect(rig.phones['a']!.offers.last.locked, isTrue, reason: 'the other seats stay locked');

    await _advance(tester, rig.clock, 5000);
    expect(rig.controller.isRunning, isTrue, reason: 'no hold is left to close the stop');
  });

  _rigTest('relock after the undo: a fresh hold of min(5 s, left)', (tester) async {
    final rig = await _rig(tester);
    await _start(tester, rig);
    _lock(rig, _seats);
    await _advance(tester, rig.clock, 3000);
    rig.round.pick('b', pickId: stopSaveId);
    await _settle(tester);
    final before = _counts(rig);

    _lock(rig, ['b']);
    await _settle(tester);

    expect(rig.controller.holdLeftMs, closeTo(_holdMs, _slackMs), reason: 'a fresh 5 s, not the 2 s that were left');
    _expectSent(rig, before, got: _seats.toSet(), endsInMs: _holdMs, why: 'the relock starts a hold');
    await _expectClosesIn(tester, rig, _holdMs);
  });

  _rigTest('relock late after the undo: the fresh hold never goes beyond the stop end', (tester) async {
    final rig = await _rig(tester);
    await _start(tester, rig);
    _lock(rig, _seats);
    await _advance(tester, rig.clock, 2000);
    rig.round.pick('b', pickId: stopSaveId);
    await _advance(tester, rig.clock, 25500);
    expect(rig.controller.secondsLeft, 3, reason: '2.5 s of the stop are left');
    final before = _counts(rig);

    _lock(rig, ['b']);
    await _settle(tester);

    expect(rig.controller.holdLeftMs, closeTo(2500, _slackMs));
    expect(rig.controller.holdSecondsLeft, 3);
    _expectSent(rig, before, got: _seats.toSet(), endsInMs: 2500, why: 'the capped hold');
    await _expectClosesIn(tester, rig, 2500);
  });

  _rigTest('the same locked picks re-sent (identical pick message) do not restart: holdLeftMs keeps counting', (
    tester,
  ) async {
    final rig = await _rig(tester);
    await _start(tester, rig);
    for (final id in _seats) {
      await _wirePick(tester, rig, id);
    }
    expect(rig.controller.holdLeftMs, closeTo(_holdMs, _slackMs));
    await _advance(tester, rig.clock, 2000);
    final before = _counts(rig);
    var stopChanges = 0;
    final sub = rig.controller.changes.listen((_) => stopChanges++);

    await _wirePick(tester, rig, 'a');

    expect(stopChanges, 1, reason: 'the identical pick did reach the controller as a change');
    expect(rig.controller.holdLeftMs, closeTo(3000, _slackMs), reason: 'the count went on, it did not restart at 5 s');
    _expectSent(rig, before, got: {}, why: 'a no-change sends nothing');
    await _expectClosesIn(tester, rig, 3000);
    await tester.runAsync(sub.cancel);
  });

  _rigTest('a re-lock with another card while locked restarts', (tester) async {
    final rig = await _rig(tester);
    expect(rig.night.bolts('a'), greaterThanOrEqualTo(rig.night.rules.tileCost), reason: 'seat a can afford a Build');
    await _start(tester, rig);
    _lock(rig, _seats);
    await _advance(tester, rig.clock, 2000);
    final before = _counts(rig);

    rig.round.pick('a', pickId: stopBuildId, locked: true);
    await _settle(tester);

    expect(rig.round.heldPicks['a']!.cardId, stopBuildId, reason: 'the new pick was stored');
    expect(rig.controller.holdLeftMs, closeTo(_holdMs, _slackMs), reason: 'a fresh 5 s');
    _expectSent(rig, before, got: _seats.toSet(), endsInMs: _holdMs, why: 'the changed pick restarts the hold');
    await _expectClosesIn(tester, rig, _holdMs);
  });

  _rigTest('an away default landing (the last unlocked seat becomes locked by default) starts the hold', (
    tester,
  ) async {
    final rig = await _rig(tester, graceMs: _shortGraceMs);
    await _start(tester, rig);
    _lock(rig, ['a', 'b', 'c']);
    rig.phones['d']!.client.disconnect();
    await _until(tester, () => !_isPhoneConnected(rig, 'd'), 'phone d dropped');
    expect(rig.controller.holdLeftMs, isNull, reason: 'seat d is away and unlocked');
    final before = _counts(rig);

    await _advance(tester, rig.clock, _shortGraceMs);

    expect(rig.controller.lockedIds, contains('d'), reason: 'the grace ended and d got its default');
    expect(rig.controller.holdSecondsLeft, 5);
    _expectSent(rig, before, got: {'a', 'b', 'c'}, endsInMs: _holdMs, why: 'the connected phones hear the hold');
    await _expectClosesIn(tester, rig, _holdMs);
  });

  _rigTest('reconnect at 2 s left continues the count', (tester) async {
    final rig = await _rig(tester);
    await _start(tester, rig);
    for (final id in _seats) {
      await _wirePick(tester, rig, id);
    }
    await _advance(tester, rig.clock, 3000);
    final before = _counts(rig);

    rig.phones['a']!.client.disconnect();
    await _until(tester, () => !_isPhoneConnected(rig, 'a'), 'phone a dropped');
    expect(rig.round.lockedIds, contains('a'), reason: 'the drop does not unlock the seat');
    expect(rig.controller.holdLeftMs, closeTo(2000, _slackMs));
    _expectSent(rig, before, got: {}, why: 'a drop of a locked seat changes nothing');

    await _connect(tester, rig, 'a');

    expect(rig.controller.holdLeftMs, closeTo(2000, _slackMs), reason: 'the reconnect did not restart the hold');
    expect(rig.round.lockedIds, contains('a'), reason: 'the returned seat is still locked');
    _expectSent(rig, before, got: {'a'}, endsInMs: 2000, why: 'the returning phone gets the hold left');
    expect(rig.phones['a']!.offers.last.locked, isTrue);
    await _expectClosesIn(tester, rig, 2000);
  });

  _rigTest('pause at 3 s left freezes holdLeftMs; resume continues at 3 s; the stop closes 3 s after resume', (
    tester,
  ) async {
    final rig = await _rig(tester);
    await _start(tester, rig);
    _lock(rig, _seats);
    await _advance(tester, rig.clock, 2000);
    var before = _counts(rig);

    rig.controller.pause();
    await _settle(tester);
    _expectSent(rig, before, got: _seats.toSet(), endsInMs: 3000, why: 'the pause');
    expect(rig.phones['a']!.offers.last.paused, isTrue);
    await _advance(tester, rig.clock, 10000);
    expect(rig.controller.isRunning, isTrue, reason: 'a paused hold does not run');
    expect(rig.controller.holdLeftMs, closeTo(3000, _slackMs), reason: 'frozen');
    expect(rig.controller.holdSecondsLeft, 3);
    _expectSent(rig, before, got: _seats.toSet(), why: 'nothing more while paused');

    before = _counts(rig);
    rig.controller.resume();
    await _settle(tester);
    expect(rig.controller.holdLeftMs, closeTo(3000, _slackMs), reason: 'it continues from the frozen value');
    _expectSent(rig, before, got: _seats.toSet(), endsInMs: 3000, why: 'the resume: the round resends once, not twice');
    expect(rig.phones['a']!.offers.last.paused, isFalse);
    await _expectClosesIn(tester, rig, 3000);
  });

  _rigTest('a seat away and unlocked: no hold, the stop waits for the grace/stop end', (tester) async {
    final rig = await _rig(tester, phoneIds: ['a', 'b', 'c']);
    await _start(tester, rig);
    final before = _counts(rig);
    _lock(rig, ['a', 'b', 'c']);
    await _advance(tester, rig.clock, 10000);

    expect(rig.controller.isRunning, isTrue);
    expect(rig.controller.holdLeftMs, isNull);
    expect(rig.controller.holdSecondsLeft, isNull);
    _expectSent(rig, before, got: {}, why: 'no hold, no countdown');

    await _expectClosesIn(tester, rig, _stopMs - 10000);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;
    expect(reveals.singleWhere((r) => r.playerId == 'd').byDefault, isTrue, reason: 'the deadline defaulted d');
  });

  _rigTest('gate pick round: locking the winner starts no hold and sends no showCountdown', (tester) async {
    final rig = await _rig(tester, gateRound: true);
    await _start(tester, rig);
    expect(rig.controller.isGatePick, isTrue);
    final before = _counts(rig);

    rig.round.pick('a', pickId: '${gateCardPrefix}b', locked: true);
    await _advance(tester, rig.clock, _holdMs + 1000);

    expect(rig.controller.isGatePick, isTrue, reason: 'the winner locked, and the pick round still waits for its end');
    expect(rig.controller.holdLeftMs, isNull);
    expect(rig.controller.holdSecondsLeft, isNull);
    _expectSent(rig, before, got: {}, why: 'the pick round shows no countdown');
  });

  _rigTest('the phones: hold start, no change, a late connect and a drop, one send per phone per event', (
    tester,
  ) async {
    final rig = await _rig(tester, phoneIds: ['a', 'b', 'c']);
    await _start(tester, rig);
    for (final id in ['a', 'b', 'c']) {
      await _wirePick(tester, rig, id);
    }
    var before = _counts(rig);

    rig.round.pick('d', pickId: stopSaveId, locked: true);
    await _settle(tester);
    _expectSent(rig, before, got: {'a', 'b', 'c'}, endsInMs: _holdMs, why: 'hold start');
    for (final id in ['a', 'b', 'c']) {
      expect(rig.phones[id]!.offers.last.locked, isTrue, reason: '$id is shown locked in the countdown');
    }

    await _advance(tester, rig.clock, 1000);
    before = _counts(rig);
    await _connect(tester, rig, 'd');
    _expectSent(rig, before, got: {'d'}, endsInMs: 4000, why: 'a phone that connects during the hold');
    expect(rig.phones['d']!.offers.last.locked, isTrue);

    before = _counts(rig);
    await _wirePick(tester, rig, 'a');
    _expectSent(rig, before, got: {}, why: 'an identical re-sent pick');

    await _advance(tester, rig.clock, 1000);
    before = _counts(rig);
    await _wirePick(tester, rig, 'b', locked: false);
    _expectSent(
      rig,
      before,
      got: _seats.toSet(),
      endsInMs: _stopMs - 2000,
      why: 'the drop: the real time left, to all',
    );
    expect(rig.phones['b']!.offers.last.locked, isFalse);
    expect(rig.phones['c']!.offers.last.locked, isTrue, reason: 'a phone that did not change still gets the message');
  });
}
