import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

void main() {
  group('Bolt Hog', () {
    test('is the rally\'s award, titled Bolt Hog', () {
      expect(NightAward.boltHog.title, 'Bolt Hog');
      expect(NightAward.boltHog.game, NightAwardGame.rally);
    });

    test('says the owner\'s words: bolts picked up over the whole night', () {
      expect(NightAward.boltHog.line, 'Most bolts picked up tonight');
    });

    test('is never drawn for a night with no rally in its games', () {
      const withoutRally = {NightAwardGame.puzzle, NightAwardGame.bumper};
      for (var seed = 0; seed < 300; seed++) {
        expect(
          drawAwards(Random(seed), games: withoutRally),
          isNot(contains(NightAward.boltHog)),
          reason: 'seed $seed',
        );
      }
    });

    test('is drawn for a night whose games include the rally', () {
      const withRally = {NightAwardGame.puzzle, NightAwardGame.bumper, NightAwardGame.rally};
      final drawnSomewhere = [
        for (var seed = 0; seed < 300; seed++)
          if (drawAwards(Random(seed), games: withRally).contains(NightAward.boltHog)) seed,
      ];
      expect(drawnSomewhere, isNotEmpty);
    });

    test('goes to the player with the most bolts', () {
      final outcomes = decideAwards(
        awards: [NightAward.boltHog],
        counters: {
          'a': {'bolts': 4},
          'b': {'bolts': 7},
          'c': {'bolts': 2},
        },
        roundsWon: const {},
        lastRoundPoints: const {},
        people: {'a', 'b', 'c'},
      );
      expect(outcomes.single.winners, ['b']);
      expect(outcomes.single.value, 7);
    });

    test('is shared by every player level with the most bolts', () {
      final outcomes = decideAwards(
        awards: [NightAward.boltHog],
        counters: {
          'a': {'bolts': 7},
          'b': {'bolts': 7},
          'c': {'bolts': 3},
        },
        roundsWon: const {},
        lastRoundPoints: const {},
        people: {'a', 'b', 'c'},
      );
      expect(outcomes.single.winners, ['a', 'b']);
      expect(outcomes.single.value, 7);
    });

    test('is not won with no bolts, and nobody is named when no player has a bolts stat', () {
      final outcomes = decideAwards(
        awards: [NightAward.boltHog],
        counters: {
          'a': {'bolts': 0},
          'b': {'coins': 9},
        },
        roundsWon: const {},
        lastRoundPoints: const {},
        people: {'a', 'b'},
      );
      expect(outcomes.single.isWon, isFalse);
      expect(outcomes.single.value, isNull);
    });
  });
}
