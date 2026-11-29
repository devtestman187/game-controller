import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:protocol/protocol.dart';

/// Gives each player in the place order a round puts them in: the first listed is 2nd, so nobody is 1st.
final class _NobodyFirst implements RoundPlacing {
  /// Creates the placing that gives no player place 1.
  const _NobodyFirst();

  @override
  Map<String, int> placeRound(List<String> playerIds) => {
    for (var index = 0; index < playerIds.length; index++) playerIds[index]: index + 2,
  };
}

/// A night of [players] that has played [games] stub rounds, so the first player is 1st in each.
CityNight _playedNight({required List<String> players, int games = 1}) {
  final night = CityNight.start(playerIds: players);
  for (var game = 0; game < games; game++) {
    night.applyRound(const StubRoundPlacing());
  }
  return night;
}

/// A two-player night after five stub rounds, where p2 has enough Bolts to build [tiles] tiles.
CityNight _nightWithTiles(int tiles) {
  final night = _playedNight(players: const ['p1', 'p2'], games: 5);
  for (var tile = 0; tile < tiles; tile++) {
    night.build('p2', 1);
  }
  return night;
}

void main() {
  const rules = CityRules.standard;

  group('the gate winner', () {
    test('is the one player on place 1 in the last round', () {
      final night = _playedNight(players: const ['p1', 'p2']);

      expect(gateWinnerOf(night), 'p1');
    });

    test('is the one team winner, when a team round names one winner', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2']);
      night.applyRound(const StubRoundPlacing(), teamWinners: const {'p2'});

      expect(gateWinnerOf(night), 'p2');
    });

    test('is null when no round has been applied', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2']);

      expect(gateWinnerOf(night), isNull);
    });

    test('is null when two players share place 1 in a team win', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2']);
      night.applyRound(const StubRoundPlacing(), teamWinners: const {'p1', 'p2'});

      expect(gateWinnerOf(night), isNull);
    });

    test('is null when two players share place 1 in a drawn team round', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2']);
      night.applyRound(const StubRoundPlacing(), teamDraw: true);

      expect(gateWinnerOf(night), isNull);
    });

    test('is null when nobody is on place 1', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2']);
      night.applyRound(const _NobodyFirst());

      expect(gateWinnerOf(night), isNull);
    });
  });

  group('the gate pick is due', () {
    test('only in the gate game, with no gate placed, on a night that is not kids', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2']);

      for (var round = 0; round <= rules.nightGames; round++) {
        expect(gatePickDue(night, round), round == rules.gateGame, reason: 'round $round');
      }
    });

    test('is false once a gate is placed on the night', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2']);
      night.board.placeGate(gateOn(night, 'p2'));

      expect(gatePickDue(night, rules.gateGame), isFalse);
    });

    test('is false on a kids night, even in the gate game', () {
      final kidsNight = CityNight.start(playerIds: const ['p1', 'p2'], kids: true);

      expect(gatePickDue(kidsNight, kidsNight.rules.gateGame), isFalse);
    });
  });

  group('the gate rivals', () {
    test('are every other player in slot order, never the winner', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2', 'p3']);

      expect(gateRivals(night, 'p2'), ['p1', 'p3']);
    });

    test('leave out a rival whose next unbuilt tile is the Plaza', () {
      final night = _nightWithTiles(rules.roadLength - 1);

      expect(gateRivals(night, 'p1'), isEmpty);
    });

    test('keep a rival with one tile left before the Plaza', () {
      final night = _nightWithTiles(rules.roadLength - 2);

      expect(gateRivals(night, 'p1'), ['p2']);
    });
  });

  group('the gate cards', () {
    test('make one card per rival, with the gate prefix and the name', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2', 'p3']);

      final cards = gateCards(night, 'p1', nameOf: (id) => 'Name $id');

      expect(cards.map((card) => card.id), ['${gateCardPrefix}p2', '${gateCardPrefix}p3']);
      expect(cards.map((card) => card.title), ['Name p2', 'Name p3']);
    });

    test('use the player id as the title when no name is given', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2']);

      final cards = gateCards(night, 'p1');

      expect(cards.single, isA<ChoiceCard>());
      expect(cards.single.title, 'p2');
    });
  });

  group('the gate on a rival', () {
    test('stands on the rival road at the rival next unbuilt tile, as a broken bridge', () {
      final night = _nightWithTiles(2);

      final gate = gateOn(night, 'p2');

      expect(gate.roadId, night.tokenOf('p2')!.roadId);
      expect(gate.tileIndex, night.tilesBuilt('p2'));
      expect(gate.tileIndex, 2);
      expect(gate.kind, GateKind.brokenBridge);
    });

    test('is accepted by the board, and gates the rival next build', () {
      final night = _nightWithTiles(2);

      night.board.placeGate(gateOn(night, 'p2'));

      expect(night.board.gate, isNotNull);
      expect(night.nextTileGated('p2'), isTrue);
    });
  });

  group('the target of a gate card', () {
    test('is the player id after the prefix', () {
      expect(gateTargetOfCard('gate:p2'), 'p2');
    });

    test('is null for a card that is not a gate card', () {
      expect(gateTargetOfCard('save'), isNull);
    });

    test('is null for no card', () {
      expect(gateTargetOfCard(null), isNull);
    });

    test('is null for the prefix alone, with no player after it', () {
      expect(gateTargetOfCard(gateCardPrefix), isNull);
    });
  });
}
