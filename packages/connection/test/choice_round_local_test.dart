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

/// The grace time the away tests use, in ms. A player with no phone is away from the start.
const _graceMs = 300;

/// A round that lasts long enough for a test to close it by hand.
const _longRound = Duration(seconds: 30);

/// How long a test waits past the grace time, so an away timer has surely fired.
const _pastGrace = Duration(milliseconds: 600);

/// The most time a test waits for a player to be locked, so a stuck test fails.
const _waitLimit = Duration(seconds: 5);

final class _Setup {
  _Setup(this.server, this.phone1, this.phone2, this.round);

  final HostServer server;
  final WirePhone phone1;
  final WirePhone phone2;
  final ChoiceRound round;
}

/// A round over [players] with [local] as its local seats. phone-1 is always a capable phone;
/// phone-2 is a capable phone too unless [phone2Capable] is false (an old phone).
Future<_Setup> _setup(
  TestTransport t, {
  List<String> players = const ['phone-1', 'phone-2'],
  Set<String> local = const {},
  bool phone2Capable = true,
}) async {
  final server = await startHost(t);
  final phone1 = await WirePhone.open(
    server,
    t,
    controllerId: 'phone-1',
    capabilities: const [Capability.choices],
    code: server.pairingCode,
  );
  final phone2 = await WirePhone.open(
    server,
    t,
    controllerId: 'phone-2',
    capabilities: phone2Capable ? const [Capability.choices] : const <String>[],
    code: server.pairingCode,
  );
  final round = ChoiceRound(
    server: server,
    players: players,
    localPlayers: local,
    setup: ChoiceRoundSetup(round: 7, title: 'Shop', cardsFor: (_) => _cards, defaultId: 'save', currency: 'Bolts'),
    timing: ChoiceTiming(
      duration: _longRound,
      grace: const Duration(milliseconds: _graceMs),
      nowMs: () => 0,
    ),
  );
  addTearDown(round.dispose);
  await phone1.drain();
  await phone2.drain();
  round.start();
  await phone1.drain();
  await phone2.drain();
  return _Setup(server, phone1, phone2, round);
}

/// Waits until [id] is locked in the round, by a pick or by the default.
Future<void> _untilLocked(ChoiceRound round, String id) async {
  bool locked() => round.lockedIds.contains(id);
  if (locked()) return;
  await round.changes.firstWhere((_) => locked()).timeout(_waitLimit);
}

void main() {
  for (final t in TestTransport.values) {
    group(t.name, () {
      test('a local player is sent no choices and no end, while a remote player is sent both', () async {
        final s = await _setup(t, local: const {'phone-2'});

        expect(s.phone1.fromHost.whereType<ChoicesMessage>(), hasLength(1));
        expect(s.phone2.fromHost.whereType<ChoicesMessage>(), isEmpty);

        s.round.close();
        await s.phone1.drain();
        await s.phone2.drain();

        expect(s.phone1.fromHost.whereType<ChoicesEndMessage>(), hasLength(1));
        expect(s.phone2.fromHost.whereType<ChoicesEndMessage>(), isEmpty);
      });

      test('a local player with no phone is never defaulted by the grace timer', () async {
        final s = await _setup(t, players: const ['phone-1', 'local-1'], local: const {'local-1'});

        await Future<void>.delayed(_pastGrace);

        expect(s.round.lockedIds, isEmpty);
        expect(s.round.close()['local-1'], const ChoiceOutcome(cardId: 'save', count: 1, byDefault: true));
      });

      test('a local pick is stored, locked in, and kept at the close', () async {
        final s = await _setup(t, players: const ['phone-1', 'local-1'], local: const {'local-1'});

        s.round.pick('local-1', pickId: 'build', count: 2, locked: true);

        expect(s.round.lockedIds, {'local-1'});
        expect(s.round.close()['local-1'], const ChoiceOutcome(cardId: 'build', count: 2, byDefault: false));
      });

      test('a local player is not defaulted after pause and resume', () async {
        final s = await _setup(t, players: const ['phone-1', 'local-1'], local: const {'local-1'});

        s.round.pause();
        s.round.resume();
        await Future<void>.delayed(_pastGrace);

        expect(s.round.lockedIds, isEmpty);
      });

      test('a round with a remote and a local player sends to the remote and defaults the away remote only', () async {
        final s = await _setup(t, players: const ['phone-1', 'local-1'], local: const {'local-1'});
        s.phone1.send(const ChoicePickMessage(round: 7, pick: 'build', count: 2));
        await s.phone1.drain();
        expect(s.phone1.fromHost.whereType<ChoicesMessage>(), hasLength(1));

        s.server.dropAllConnections();
        await _untilLocked(s.round, 'phone-1');

        expect(s.round.lockedIds, {'phone-1'});
        expect(s.round.close()['phone-1'], const ChoiceOutcome(cardId: 'save', count: 1, byDefault: true));
        expect(s.round.close()['local-1'], const ChoiceOutcome(cardId: 'save', count: 1, byDefault: true));
      });

      test(
        'OldPhoneChoices sets up no buttons or status for a local id, even an old phone that is connected',
        () async {
          final s = await _setup(t, local: const {'phone-2'}, phone2Capable: false);
          final host = MemoryGameHost();
          final input = StreamController<ControllerMessage>();
          addTearDown(input.close);
          final choices = OldPhoneChoices(round: s.round, host: host, input: input.stream);
          addTearDown(choices.dispose);

          choices.start();

          expect(host.layouts.containsKey('phone-2'), isFalse);
          expect(host.statuses.containsKey('phone-2'), isFalse);
        },
      );
    });
  }
}
