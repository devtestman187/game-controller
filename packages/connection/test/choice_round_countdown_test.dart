import 'dart:async';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'helpers.dart';
import 'wire_phone.dart';

const _cards = [
  ChoiceCard(id: 'save', title: 'Save +2'),
  ChoiceCard(id: 'build', title: 'Build', cost: 3, maxCount: 3),
];

/// A round that lasts long enough for a test to close it by hand.
const _longRound = Duration(seconds: 30);

/// A grace time no test waits out.
const _longGrace = Duration(seconds: 60);

/// A grace time a test waits out in real time.
const _shortGrace = Duration(milliseconds: 200);

/// A round the end timer ends during the test, in real time.
const _midRound = Duration(milliseconds: 1200);

/// A wait past the shown time of [_midRound] but well inside its own length.
const _insideRound = Duration(milliseconds: 500);

/// The most time a test waits for the round to reach a state, so a stuck test fails.
const _waitLimit = Duration(seconds: 5);

/// The fake-clock reading a test shows a countdown at: 25 s of the long round are left.
const _atMs = 5000;

/// The time the phones are told is left in most tests.
const _shownMs = 5000;

final class _Clock {
  int ms = 0;
}

/// A round over phone-1 and phone-4 (connected phones), phone-2 (a local seat that has a connected phone
/// of its own) and phone-3 (a phone that is not connected).
final class _Setup {
  _Setup(this.server, this.t, this.round, this.clock, this.p1, this.p2, this.p3, this.p4);

  final HostServer server;
  final TestTransport t;
  final ChoiceRound round;
  final _Clock clock;
  WirePhone p1;
  WirePhone p2;
  final WirePhone p3;
  WirePhone p4;

  /// The ChoicesMessages [p] has been sent so far.
  static List<ChoicesMessage> states(WirePhone p) => p.fromHost.whereType<ChoicesMessage>().toList();

  /// Lets every message the host has sent so far reach the phones.
  Future<void> drainAll() async {
    // p3 is not connected, so it cannot answer a ping.
    for (final p in [p1, p2, p4]) {
      await p.drain();
    }
  }

  /// Drops every connection and waits until the round's phones show as away.
  Future<void> dropAll() async {
    server.dropAllConnections();
    await hostUntil(
      server,
      (h) =>
          stateOf(h, 'phone-1') == ControllerState.disconnected &&
          stateOf(h, 'phone-4') == ControllerState.disconnected,
    );
  }

  /// Opens a new connection for [id] and waits until the host shows it connected.
  Future<WirePhone> reopen(String id, {bool capable = true}) async {
    final phone = await WirePhone.open(
      server,
      t,
      controllerId: id,
      capabilities: capable ? const [Capability.choices] : const <String>[],
      code: server.pairingCode,
    );
    await hostUntil(server, (h) => stateOf(h, id) == ControllerState.connected);
    await phone.drain();
    return phone;
  }
}

Future<_Setup> _setup(
  TestTransport t, {
  Duration duration = _longRound,
  Duration grace = _longGrace,
  bool start = true,
}) async {
  final server = await startHost(t);
  Future<WirePhone> open(String id) =>
      WirePhone.open(server, t, controllerId: id, capabilities: const [Capability.choices], code: server.pairingCode);
  var p1 = await open('phone-1');
  var p2 = await open('phone-2');
  final p3 = await open('phone-3');
  var p4 = await open('phone-4');
  final clock = _Clock();
  final round = ChoiceRound(
    server: server,
    players: const ['phone-1', 'phone-2', 'phone-3', 'phone-4'],
    localPlayers: const {'phone-2'},
    setup: ChoiceRoundSetup(round: 7, title: 'Shop', cardsFor: (_) => _cards, defaultId: 'save', currency: 'Bolts'),
    timing: ChoiceTiming(duration: duration, grace: grace, nowMs: () => clock.ms),
  );
  addTearDown(round.dispose);
  final s = _Setup(server, t, round, clock, p1, p2, p3, p4);
  // phone-3 drops before the round starts, so it is away for the whole test.
  server.dropAllConnections();
  await hostUntil(
    server,
    (h) => ['phone-1', 'phone-2', 'phone-3', 'phone-4'].every((id) => stateOf(h, id) == ControllerState.disconnected),
  );
  p1 = await s.reopen('phone-1');
  p2 = await s.reopen('phone-2');
  p4 = await s.reopen('phone-4');
  s
    ..p1 = p1
    ..p2 = p2
    ..p4 = p4;
  if (start) round.start();
  await s.drainAll();
  return s;
}

Future<void> _untilClosed(ChoiceRound round) async {
  if (round.isClosed) return;
  await round.changes.firstWhere((_) => round.isClosed).timeout(_waitLimit);
}

Future<void> _untilLocked(ChoiceRound round, Set<String> ids) async {
  if (round.lockedIds.containsAll(ids)) return;
  await round.changes.firstWhere((_) => round.lockedIds.containsAll(ids)).timeout(_waitLimit);
}

void main() {
  for (final t in TestTransport.values) {
    group(t.name, () {
      test('showCountdown tells every connected remote phone the shown time and nobody else', () async {
        final s = await _setup(t);
        s.clock.ms = _atMs;
        s.round.pick('phone-1', pickId: 'build', count: 2, locked: true);
        final before = [
          for (final p in [s.p1, s.p2, s.p3, s.p4]) _Setup.states(p).length,
        ];

        s.round.showCountdown(_shownMs);
        await s.drainAll();

        final one = _Setup.states(s.p1);
        final four = _Setup.states(s.p4);
        expect(one, hasLength(before[0] + 1));
        expect(four, hasLength(before[3] + 1));
        expect(one.last.endsInMs, _shownMs);
        expect(one.last.title, 'Shop');
        expect(one.last.cards, _cards);
        expect(one.last.picked, 'build');
        expect(one.last.pickedCount, 2);
        expect(one.last.locked, isTrue);
        expect(one.last.paused, isFalse);
        expect(four.last.endsInMs, _shownMs);
        expect(four.last.picked, isNull);
        expect(four.last.locked, isFalse);
        expect(_Setup.states(s.p2), hasLength(before[1]));
        expect(_Setup.states(s.p3), hasLength(before[2]));
      });

      test('two showCountdown calls in a row send twice', () async {
        final s = await _setup(t);
        s.clock.ms = _atMs;
        final before = _Setup.states(s.p1).length;

        s.round.showCountdown(_shownMs);
        s.round.showCountdown(_shownMs);
        await s.drainAll();

        expect(_Setup.states(s.p1), hasLength(before + 2));
      });

      test('showCountdown(null) later tells each connected phone the real time left', () async {
        final s = await _setup(t);
        s.clock.ms = _atMs;
        s.round.showCountdown(_shownMs);
        s.clock.ms = _atMs + 7000;

        s.round.showCountdown(null);
        await s.drainAll();

        // 30 s round, 12 s passed.
        expect(_Setup.states(s.p1).last.endsInMs, 18000);
        expect(_Setup.states(s.p4).last.endsInMs, 18000);
      });

      test('a phone that reconnects while the countdown is shown is sent the shortened time', () async {
        final s = await _setup(t);
        s.clock.ms = _atMs;
        s.round.showCountdown(_shownMs);
        await s.dropAll();
        s.clock.ms = _atMs + 2000;

        final back = await s.reopen('phone-1');

        expect(_Setup.states(back).single.endsInMs, _shownMs - 2000);
      });

      test('a refused pick over a default carries the shown time in the resend', () async {
        final s = await _setup(t, grace: _shortGrace);
        s.clock.ms = _atMs;
        s.round.showCountdown(_shownMs);
        await s.dropAll();
        await _untilLocked(s.round, {'phone-1'});
        final back = await s.reopen('phone-1');
        s.clock.ms = _atMs + 1000;

        back.send(const ChoicePickMessage(round: 7, pick: 'build', count: 2));
        await back.drain();

        final last = _Setup.states(back).last;
        expect(last.endsInMs, _shownMs - 1000);
        expect(last.picked, 'save');
        expect(last.locked, isTrue);
      });

      test('pause freezes the shown time, resume continues it, and the round closes at its own end', () async {
        final s = await _setup(t);
        s.clock.ms = _atMs;
        s.round.showCountdown(_shownMs);
        s.clock.ms = _atMs + 2000;

        s.round.pause();
        await s.drainAll();
        s.clock.ms = _atMs + 9000;
        s.round.resume();
        await s.drainAll();

        final sent = _Setup.states(s.p1);
        expect(sent[sent.length - 2].paused, isTrue);
        expect(sent[sent.length - 2].endsInMs, _shownMs - 2000);
        expect(sent.last.paused, isFalse);
        expect(sent.last.endsInMs, _shownMs - 2000);
        expect(_Setup.states(s.p4).last.endsInMs, _shownMs - 2000);
        expect(s.round.isClosed, isFalse);

        // The shown time runs on after the resume: a phone that comes back 1 s later is told 1 s less.
        await s.dropAll();
        s.clock.ms = _atMs + 10000;
        final back = await s.reopen('phone-1');
        expect(_Setup.states(back).single.endsInMs, _shownMs - 3000);
      });

      test('the round closes at its own end time, not at the shown one', () async {
        final s = await _setup(t, duration: _midRound);
        s.round.showCountdown(100);

        await Future<void>.delayed(_insideRound);
        expect(s.round.isClosed, isFalse);
        await _untilClosed(s.round);

        expect(s.round.outcomes, hasLength(4));
      });

      test('showCountdown before start stores nothing and sends nothing', () async {
        final s = await _setup(t, start: false);

        s.round.showCountdown(_shownMs);
        await s.drainAll();
        expect(_Setup.states(s.p1), isEmpty);
        s.round.start();
        await s.drainAll();

        expect(_Setup.states(s.p1).single.endsInMs, _longRound.inMilliseconds);
      });

      test('showCountdown after close sends nothing', () async {
        final s = await _setup(t);
        s.round.close();
        await s.drainAll();
        final before = _Setup.states(s.p1).length;

        s.round.showCountdown(_shownMs);
        await s.drainAll();

        expect(_Setup.states(s.p1), hasLength(before));
        expect(s.p1.fromHost.whereType<ChoicesEndMessage>(), hasLength(1));
      });

      test('showCountdown after dispose sends nothing', () async {
        final s = await _setup(t);
        await s.round.dispose();
        final before = _Setup.states(s.p1).length;

        s.round.showCountdown(_shownMs);
        await s.drainAll();

        expect(_Setup.states(s.p1), hasLength(before));
      });

      test('heldPicks lists every stored pick, locked or not, and does not change lockedIds', () async {
        final s = await _setup(t);
        expect(s.round.heldPicks, isEmpty);

        s.round.pick('phone-1', pickId: 'build', count: 2);
        s.round.pick('phone-4', pickId: 'save', locked: true);

        expect(s.round.heldPicks, {
          'phone-1': const ChoiceOutcome(cardId: 'build', count: 2, byDefault: false),
          'phone-4': const ChoiceOutcome(cardId: 'save', count: 1, byDefault: false),
        });
        expect(s.round.lockedIds, {'phone-4'});
      });

      test('heldPicks shows an away default as byDefault', () async {
        final s = await _setup(t, grace: _shortGrace);
        await s.dropAll();
        await _untilLocked(s.round, {'phone-1', 'phone-4'});

        expect(s.round.heldPicks['phone-1'], const ChoiceOutcome(cardId: 'save', count: 1, byDefault: true));
      });

      test('mutating the heldPicks map does not change the round', () async {
        final s = await _setup(t);
        s.round.pick('phone-1', pickId: 'build', count: 2);
        final held = s.round.heldPicks;

        try {
          held['phone-4'] = const ChoiceOutcome(cardId: 'save', count: 1, byDefault: false);
          held.remove('phone-1');
        } on UnsupportedError {
          // An unmodifiable map refuses the change; either way the round is unchanged.
        }
        s.round.pick('phone-4', pickId: 'save');

        expect(held.containsKey('phone-4'), isFalse);
        expect(s.round.heldPicks.keys, {'phone-1', 'phone-4'});
        expect(s.round.heldPicks['phone-1']?.cardId, 'build');
        expect(s.round.lockedIds, isEmpty);
      });

      test('without showCountdown the phones are told the real time left', () async {
        final s = await _setup(t);
        s.clock.ms = _atMs;
        s.round.pause();
        s.clock.ms = _atMs * 2;
        s.round.resume();
        await s.drainAll();

        final sent = _Setup.states(s.p1);
        expect(sent.map((m) => m.endsInMs), [
          _longRound.inMilliseconds,
          _longRound.inMilliseconds - _atMs,
          _longRound.inMilliseconds - _atMs,
        ]);
      });
    });
  }
}
