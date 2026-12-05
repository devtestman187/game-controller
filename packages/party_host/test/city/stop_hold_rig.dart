import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:protocol/protocol.dart' show Capability, ChoicePickMessage, ChoicesMessage;

/// The rig of the stop's 5 s hold ("Building in 5..1") tests, shared by the `stop_countdown_hold*_test.dart` files.
///
/// The rig is the one of `stop_lock_hold_test.dart` (a real [HostServer] on an [InProcessListener], an injected clock
/// that the timers' `tester.pump` moves together with it) with real [ControllerClient] phones on the same link. The
/// phones record every [ChoicesMessage] they get, so `endsInMs` is read from what a phone was really sent, and the
/// resends are counted per phone and per event.
const rigSeats = ['a', 'b', 'c', 'd'];

/// How far a fake-clock test steps past a moment, in ms, so a timer due at it has fired.
const pastMs = 2;

/// How far before a moment a fake-clock test checks that nothing has happened yet, in ms.
const beforeMs = 2;

/// What a time may be off by between the controller's clock and the round's, in ms.
const slackMs = 2;

/// The hold in ms. A literal on purpose: the tests state the approved behavior and do not read it from the code.
const holdMs = 5000;

/// The stop's length in ms.
final stopMs = stopDuration.inMilliseconds;

/// The away grace a test gives a dropped seat when it wants a default before the deadline, in ms.
const shortGraceMs = 5000;

/// The most steps of zero time a test waits for something in flight to arrive.
const settleSteps = 60;

final class HoldClock {
  int ms = 1000;
}

/// A phone on the host's link: its client and every [ChoicesMessage] it was sent, oldest first.
final class HoldPhone {
  HoldPhone(this.id, this.client);

  final String id;
  final ControllerClient client;
  final offers = <ChoicesMessage>[];
  final subs = <StreamSubscription<ChoicesMessage>>[];
}

final class HoldRig {
  HoldRig({
    required this.clock,
    required this.controller,
    required this.server,
    required this.link,
    required this.night,
  });

  final HoldClock clock;
  final StopController controller;
  final HostServer server;
  final InProcessListener link;
  final CityNight night;
  final phones = <String, HoldPhone>{};

  ChoiceRound get round => controller.round!;
}

final openRigs = <HoldRig>[];

/// Closes every rig of a test, so no timer is left running (a widget test fails on one).
Future<void> closeAll(WidgetTester tester) async {
  final rigs = openRigs.toList();
  openRigs.clear();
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
void rigTest(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await closeAll(tester);
    }
  });
}

/// Pumps zero time until [done] holds (or fails): what is in flight on the in-process link needs only microtasks, and
/// the injected clock does not move.
Future<void> settleUntil(WidgetTester tester, bool Function() done, String what) async {
  for (var i = 0; i < settleSteps && !done(); i++) {
    await tester.pump();
  }
  expect(done(), isTrue, reason: 'never reached: $what');
}

/// Lets the round's pending changes reach the controller and the phones' messages arrive.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

/// Starts the stop and lets the opening message reach every connected phone.
Future<void> startStop(WidgetTester tester, HoldRig rig) async {
  rig.controller.start();
  await settle(tester);
}

/// Moves the fake timers and the injected clock on by [ms] together, after the round's pending changes are delivered
/// (the controller hears them in a microtask, and must read the clock before it moves).
Future<void> advance(WidgetTester tester, HoldClock clock, int ms) async {
  await tester.pump();
  clock.ms += ms;
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

bool isPhoneConnected(HoldRig rig, String id) => rig.server.snapshot.connected.any((c) => c.controllerId == id);

/// Connects (or reconnects) the phone of seat [id] and returns when the host lists it as connected.
Future<HoldPhone> connectPhone(WidgetTester tester, HoldRig rig, String id) async {
  HoldPhone? existing = rig.phones[id];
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
    existing = HoldPhone(id, client);
    existing.subs.add(client.choices.listen(existing.offers.add));
    rig.phones[id] = existing;
  }
  final phone = existing;
  final address = HostAddress.local(hostId: rig.server.hostId, name: rig.server.hostName);
  phone.client.connect(address, code: rig.server.pairingCode);
  await settleUntil(
    tester,
    () => phone.client.snapshot.isConnected && isPhoneConnected(rig, id),
    'phone $id connected',
  );
  await settle(tester);
  return phone;
}

/// A started host with a night of [seats] (every seat funded, so Build can be picked), phones for the seats in
/// [phoneIds] (all seats by default) and a stop controller whose away grace is [graceMs] (the stop's own by default).
/// The stop is not started.
Future<HoldRig> newRig(
  WidgetTester tester, {
  List<String> seats = rigSeats,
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
  final clock = HoldClock();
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
  final rig = HoldRig(clock: clock, controller: controller, server: server, link: link, night: night);
  openRigs.add(rig);
  for (final id in phoneIds ?? seats) {
    await connectPhone(tester, rig, id);
  }
  return rig;
}

/// Locks every seat of [ids] on the host side, as the host seat does (Save unless [pickId] says another card).
void lockSeats(HoldRig rig, Iterable<String> ids, {String pickId = stopSaveId}) {
  for (final id in ids) {
    rig.round.pick(id, pickId: pickId, locked: true);
  }
}

/// Sends a pick of seat [id] from its phone, over the wire, and waits for the host to hear it.
Future<void> wirePick(
  WidgetTester tester,
  HoldRig rig,
  String id, {
  bool locked = true,
  String pickId = stopSaveId,
}) async {
  rig.phones[id]!.client.sendChoicePick(ChoicePickMessage(round: 1, pick: pickId, locked: locked));
  await settle(tester);
}

/// How many [ChoicesMessage]s each phone has been sent so far.
Map<String, int> sentCounts(HoldRig rig) => {for (final p in rig.phones.values) p.id: p.offers.length};

/// Expects that, since [before], exactly the phones in [got] were sent one message each (the last one carrying
/// [endsInMs] within the slack, when given) and every other phone none.
void expectSent(HoldRig rig, Map<String, int> before, {required Set<String> got, int? endsInMs, String why = ''}) {
  for (final phone in rig.phones.values) {
    final sent = phone.offers.length - (before[phone.id] ?? 0);
    if (got.contains(phone.id)) {
      expect(sent, 1, reason: '$why: phone ${phone.id} is sent exactly one message');
      if (endsInMs != null) {
        expect(phone.offers.last.endsInMs, closeTo(endsInMs, slackMs), reason: '$why: phone ${phone.id} endsInMs');
      }
    } else {
      expect(sent, 0, reason: '$why: phone ${phone.id} is sent nothing');
    }
  }
}

/// Expects the stop to close [ms] after now: open [beforeMs] before, closed [pastMs] after.
Future<void> expectClosesIn(WidgetTester tester, HoldRig rig, int ms) async {
  await advance(tester, rig.clock, ms - beforeMs);
  expect(rig.controller.isRunning, isTrue, reason: 'the stop is still open $beforeMs ms before its end');
  await advance(tester, rig.clock, beforeMs + pastMs);
  await tester.runAsync(() => rig.controller.result);
  expect(rig.controller.isRunning, isFalse, reason: 'the stop is closed $pastMs ms after its end');
}
