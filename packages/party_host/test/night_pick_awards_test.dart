import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/night_awards.dart';
import 'package:party_host/src/night/pick_night_awards.dart';
import 'package:party_host/src/night/variant.dart';

/// startseq slice 4a: the start card and the map lobby share one award pick. It keeps the card's rule: three different
/// awards, one a losing player can still win and one either game can earn, drawn from the Shape Race and Bumper
/// Round awards, listed in the catalogue's order, and a seed fixes them.
void main() {
  group('pickNightAwards', () {
    test('three different awards with one losable and one either-game award, for every seed', () {
      for (var seed = 0; seed < 300; seed++) {
        final picked = pickNightAwards(Random(seed));
        expect(picked, hasLength(3), reason: 'seed $seed');
        expect(picked.toSet(), hasLength(3), reason: 'seed $seed');
        expect(picked.where((award) => award.losable), isNotEmpty, reason: 'seed $seed');
        expect(picked.where((award) => award.eitherGameCanEarnIt), isNotEmpty, reason: 'seed $seed');
      }
    });

    test('a seed fixes the three, as the card drew them before the move', () {
      expect(pickNightAwards(Random(7)).map((award) => award.title).toList(), [
        'Best Helper',
        'Cat Catcher',
        'Round Winner',
      ]);
    });

    test('never offers Bolt Hog when the night\'s games have no rally', () {
      for (var seed = 0; seed < 300; seed++) {
        expect(pickNightAwards(Random(seed)), isNot(contains(NightAward.boltHog)), reason: 'seed $seed');
        expect(
          pickNightAwards(Random(seed), games: nightAwardGames(rallyPlayable: false)),
          isNot(contains(NightAward.boltHog)),
          reason: 'seed $seed',
        );
      }
    });

    test('can offer Bolt Hog when the night\'s games include the rally', () {
      final withRally = nightAwardGames(rallyPlayable: true);
      expect(withRally, contains(VariantGame.windUpRally));
      final seeds = [
        for (var seed = 0; seed < 300; seed++)
          if (pickNightAwards(Random(seed), games: withRally).contains(NightAward.boltHog)) seed,
      ];
      expect(seeds, isNotEmpty);
    });

    test('no seed leaves the catalogue\'s order', () {
      for (var seed = 0; seed < 50; seed++) {
        final picked = pickNightAwards(Random(seed));
        final order = [for (final award in picked) NightAward.values.indexOf(award)];
        expect(order, [...order]..sort(), reason: 'seed $seed');
      }
    });
  });
}
