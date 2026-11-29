import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/src/city/night_adapter.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/night_settings.dart';

void main() {
  // Ann was placed 2nd and Ben 1st; Cy and Dee have no place stat at all.
  final placedResult = RoundResult(
    game: 'arena',
    stats: {
      'ann': {'place': 2},
      'ben': {'place': 1},
    },
  );

  group('RoundResultPlacing', () {
    test('gives each player the place stat the round recorded', () {
      final placing = RoundResultPlacing(placedResult);

      expect(placing.placeRound(['ann', 'ben']), {'ann': 2, 'ben': 1});
    });

    test('places a player with no place stat after the placed ones, in the order listed', () {
      final placing = RoundResultPlacing(placedResult);

      // The placed players hold 1 and 2, so Cy is 3rd and Dee 4th.
      expect(placing.placeRound(['cy', 'ann', 'dee', 'ben']), {'cy': 3, 'ann': 2, 'dee': 4, 'ben': 1});
    });

    test('places an unplaced player after the highest recorded place, not after the count of placed players', () {
      final gapped = RoundResultPlacing(
        RoundResult(
          game: 'arena',
          stats: {
            'ann': {'place': 3},
            'ben': {'place': 1},
          },
        ),
      );

      // Ann holds 3rd and Ben 1st, so 2nd is free and Cy is placed 4th, after the highest place.
      expect(gapped.placeRound(['cy', 'ann', 'ben']), {'cy': 4, 'ann': 3, 'ben': 1});
    });

    test('ties every listed player at 1 when the round has no places and no points', () {
      final placing = RoundResultPlacing(RoundResult(game: 'puzzle'));

      expect(placing.placeRound(['ann', 'ben', 'cy']), {'ann': 1, 'ben': 1, 'cy': 1});
    });

    test('ranks a round with no places by points, the most points first', () {
      final placing = RoundResultPlacing(RoundResult(game: 'puzzle', points: {'ann': 10, 'ben': 30, 'cy': 20}));

      expect(placing.placeRound(['ann', 'ben', 'cy']), {'ann': 3, 'ben': 1, 'cy': 2});
    });

    test('ties share the higher place when the round has no places, and the next place is skipped', () {
      final placing = RoundResultPlacing(RoundResult(game: 'puzzle', points: {'ann': 10, 'ben': 30, 'cy': 10}));

      // Ann and Cy both have 10, so both are 2nd and nobody is 3rd.
      expect(placing.placeRound(['ann', 'ben', 'cy']), {'ann': 2, 'ben': 1, 'cy': 2});
    });

    test('a player with no points entry counts as 0 points when the round has no places', () {
      final placing = RoundResultPlacing(RoundResult(game: 'puzzle', points: {'ann': 5}));

      // Ben is listed first, so a rule that ranks in listed order would put him 1st; at 0 points he is 2nd.
      expect(placing.placeRound(['ben', 'ann']), {'ben': 2, 'ann': 1});
    });

    test('ignores a place stat for a player who is not listed', () {
      final placing = RoundResultPlacing(placedResult);

      expect(placing.placeRound(['cy']), {'cy': 1});
    });

    test('refuses a player id listed twice, since one player cannot hold two places', () {
      final placing = RoundResultPlacing(placedResult);

      expect(() => placing.placeRound(['ann', 'ben', 'ann']), throwsArgumentError);
    });
  });

  group('NightChampionDecider', () {
    test('picks the entry closest to the Plaza', () {
      final decider = NightChampionDecider();
      final entries = [
        const CityChampionEntry(playerId: 'ann', plazaDistance: 4, bolts: 1),
        const CityChampionEntry(playerId: 'ben', plazaDistance: 2, bolts: 0),
      ];

      expect(decider.decideChampions(entries), {'ben'});
    });

    test('breaks an equal distance to the Plaza by the most bolts', () {
      final decider = NightChampionDecider();
      final entries = [
        const CityChampionEntry(playerId: 'ann', plazaDistance: 2, bolts: 1),
        const CityChampionEntry(playerId: 'ben', plazaDistance: 2, bolts: 3),
        const CityChampionEntry(playerId: 'cy', plazaDistance: 5, bolts: 9),
      ];

      expect(decider.decideChampions(entries), {'ben'});
    });

    test('shares the win when distance and bolts are both level', () {
      final decider = NightChampionDecider();
      final entries = [
        const CityChampionEntry(playerId: 'ann', plazaDistance: 2, bolts: 3),
        const CityChampionEntry(playerId: 'ben', plazaDistance: 2, bolts: 3),
        const CityChampionEntry(playerId: 'cy', plazaDistance: 4, bolts: 0),
      ];

      expect(decider.decideChampions(entries), {'ann', 'ben'});
    });

    test('gives an empty set when there are no entries', () {
      final decider = NightChampionDecider();

      expect(decider.decideChampions(const []), isEmpty);
    });
  });

  group('cityNightFor', () {
    test('a Kids City Rush night plays with no Roadworks offer and no gate offer', () {
      final night = cityNightFor(NightSettings.kids.copyWith(cityRush: true), ['ann', 'ben']);

      expect(night.rules.kidsPreset, isTrue);
      expect(roadworksOffered(place: 4, lowestPlace: 4, rules: night.rules), isFalse);
      expect(gateOffered(game: 3, gatesPlaced: 0, rules: night.rules), isFalse);
    });

    test('a City Rush night offers Roadworks to the last place and the gate in game 3', () {
      final night = cityNightFor(const NightSettings().copyWith(cityRush: true), ['ann', 'ben']);

      expect(night.rules.kidsPreset, isFalse);
      expect(roadworksOffered(place: 4, lowestPlace: 4, rules: night.rules), isTrue);
      expect(gateOffered(game: 3, gatesPlaced: 0, rules: night.rules), isTrue);
    });

    test('a Quick night is not City Rush, so it throws instead of starting a night', () {
      expect(() => cityNightFor(const NightSettings(), ['ann', 'ben']), throwsStateError);
    });

    test('names the champion with the real chain: the player nearest the Plaza, not every player', () {
      final night = cityNightFor(const NightSettings().copyWith(cityRush: true), ['ann', 'ben']);
      // Ann starts on tile 0 and moves to tile 1, one tile nearer the Plaza than Ben, who stays on tile 0.
      night.moveToken('ann', 1);

      expect(night.champions(), {'ann'});
    });
  });

  group('shared contract', () {
    final entries = [
      const CityChampionEntry(playerId: 'ann', plazaDistance: 4, bolts: 1),
      const CityChampionEntry(playerId: 'ben', plazaDistance: 2, bolts: 0),
    ];
    final playerIds = ['ann', 'ben', 'cy'];

    final placings = <String, RoundPlacing>{
      'stub': const StubRoundPlacing(),
      'adapter': RoundResultPlacing(placedResult),
    };
    for (final MapEntry(:key, :value) in placings.entries) {
      test('$key RoundPlacing gives exactly one placing per listed player', () {
        final places = value.placeRound(playerIds);

        expect(places.keys.toSet(), playerIds.toSet());
        expect(places.length, playerIds.length);
      });
    }

    final deciders = <String, ChampionDecider>{'stub': const StubChampionDecider(), 'adapter': NightChampionDecider()};
    for (final MapEntry(:key, :value) in deciders.entries) {
      test('$key ChampionDecider never returns an id that is not among the entries', () {
        final champions = value.decideChampions(entries);

        expect(champions.difference(entries.map((e) => e.playerId).toSet()), isEmpty);
      });
    }
  });
}
