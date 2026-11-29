import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';

const _seats = ['a', 'b', 'c', 'd'];

/// Starts one stop for [night] and returns the card setup its choice round was built with, then cancels the stop
/// so nothing is applied. Every seat is present, so the round is built.
Future<ChoiceRoundSetup> _stopSetup(HostServer server, CityNight night) async {
  late ChoiceRoundSetup setup;
  final controller = StopController(
    night: night,
    seatIds: night.playerIds,
    rounds: StopRounds(
      nowMs: () => 0,
      roundFor: (present, roundSetup, timing) {
        setup = roundSetup;
        return ChoiceRound(server: server, players: present, setup: roundSetup, timing: timing);
      },
    ),
  );
  controller.start();
  controller.cancel();
  return setup;
}

void main() {
  late HostServer server;

  setUp(() async {
    server = HostServer(hostId: 'host-1', hostName: 'Test TV', appVersion: 'test', listeners: [InProcessListener()]);
    await server.start();
  });

  tearDown(() => server.dispose());

  test('a Kids night never offers Roadworks to anyone at any stop, and places no gate', () async {
    final night = CityNight.start(playerIds: _seats, kids: true);

    for (var game = 1; game <= night.rules.nightGames; game++) {
      night.applyRound(const StubRoundPlacing());
      expect(night.lastPlaces, {'a': 1, 'b': 2, 'c': 3, 'd': 4}, reason: 'game $game');
      final setup = await _stopSetup(server, night);
      for (final id in _seats) {
        expect(setup.cardsFor(id).map((c) => c.id), isNot(contains(stopRoadworksId)), reason: '$id at game $game');
      }
    }

    expect(night.board.gate, isNull);
  });

  test('the same night without kids offers Roadworks to the last place at every stop', () async {
    final night = CityNight.start(playerIds: _seats);

    for (var game = 1; game <= night.rules.nightGames; game++) {
      night.applyRound(const StubRoundPlacing());
      final setup = await _stopSetup(server, night);
      expect(setup.cardsFor('d').map((c) => c.id), contains(stopRoadworksId), reason: 'at game $game');
      expect(setup.cardsFor('a').map((c) => c.id), isNot(contains(stopRoadworksId)), reason: 'at game $game');
    }
  });
}
