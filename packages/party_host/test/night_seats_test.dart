import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/night_seats.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;

void main() {
  group('nightSeatsPerSide', () {
    test('City Rush at 1 to 4 players: null at every level (today\'s rule)', () {
      for (final level in Level.values) {
        for (var n = 1; n <= 4; n++) {
          expect(
            nightSeatsPerSide(cityRush: true, rosterSize: n, level: level),
            isNull,
            reason: '$n at $level',
          );
        }
      }
    });

    test('Quick night: null at 1 to 8 players and every level', () {
      for (final level in Level.values) {
        for (var n = 1; n <= 8; n++) {
          expect(
            nightSeatsPerSide(cityRush: false, rosterSize: n, level: level),
            isNull,
            reason: '$n at $level',
          );
        }
      }
    });

    test('City Rush at 5, 6, 7, 8 players on Medium: ceil(n/2) = 3, 3, 4, 4', () {
      expect(
        [for (var n = 5; n <= 8; n++) nightSeatsPerSide(cityRush: true, rosterSize: n, level: Level.medium)],
        [3, 3, 4, 4],
      );
    });

    test('City Rush at 5, 6, 7, 8 players on Hard: 3, 3, 4, 4 (7 and 8 stay at 4 a side)', () {
      expect(
        [for (var n = 5; n <= 8; n++) nightSeatsPerSide(cityRush: true, rosterSize: n, level: Level.hard)],
        [3, 3, 4, 4],
      );
      expect(nightSeatsPerSide(cityRush: true, rosterSize: 7, level: Level.hard), 4);
      expect(nightSeatsPerSide(cityRush: true, rosterSize: 8, level: Level.hard), 4);
    });

    test('City Rush at 5 to 8 players on Easy: never above the Easy cap of 2', () {
      for (var n = 5; n <= 8; n++) {
        expect(
          nightSeatsPerSide(cityRush: true, rosterSize: n, level: Level.easy),
          2,
          reason: '$n at easy',
        );
      }
    });

    test('the seats always fit the roster: two sides hold every player at Medium and Hard', () {
      for (final level in [Level.medium, Level.hard]) {
        for (var n = 5; n <= 8; n++) {
          final seats = nightSeatsPerSide(cityRush: true, rosterSize: n, level: level)!;
          expect(seats * 2, greaterThanOrEqualTo(n), reason: '$n at $level');
        }
      }
    });
  });

  group('nightAllowsShapeLevel', () {
    test('City Rush at 4 players: every level is allowed', () {
      for (final level in Level.values) {
        expect(nightAllowsShapeLevel(cityRush: true, rosterSize: 4, level: level), isTrue, reason: '$level');
      }
    });

    test('City Rush at 5 to 8 players: only Medium or harder', () {
      for (var n = 5; n <= 8; n++) {
        expect(
          nightAllowsShapeLevel(cityRush: true, rosterSize: n, level: Level.easy),
          isFalse,
          reason: '$n easy',
        );
        expect(
          nightAllowsShapeLevel(cityRush: true, rosterSize: n, level: Level.medium),
          isTrue,
          reason: '$n medium',
        );
        expect(
          nightAllowsShapeLevel(cityRush: true, rosterSize: n, level: Level.hard),
          isTrue,
          reason: '$n hard',
        );
      }
    });

    test('Quick night: every level is allowed at 1 to 8 players', () {
      for (final level in Level.values) {
        for (var n = 1; n <= 8; n++) {
          expect(
            nightAllowsShapeLevel(cityRush: false, rosterSize: n, level: level),
            isTrue,
            reason: '$n at $level',
          );
        }
      }
    });
  });

  group('phoneMaySeat', () {
    const roster = ['a', 'b', 'c', 'd', 'e', 'f'];

    test('City Rush: a roster phone can take a seat', () {
      for (final id in roster) {
        expect(
          phoneMaySeat(cityRush: true, roster: roster, playerId: id),
          isTrue,
          reason: id,
        );
      }
    });

    test('City Rush: a late phone (not in the frozen roster) is never seated', () {
      expect(phoneMaySeat(cityRush: true, roster: roster, playerId: 'g'), isFalse);
    });

    test('Quick night: any phone can take a seat, as today', () {
      expect(phoneMaySeat(cityRush: false, roster: roster, playerId: 'g'), isTrue);
      expect(phoneMaySeat(cityRush: false, roster: const [], playerId: 'a'), isTrue);
    });

    test('City Rush with 1 to 4 players: a late phone watches too', () {
      expect(phoneMaySeat(cityRush: true, roster: const ['a', 'b'], playerId: 'c'), isFalse);
      expect(phoneMaySeat(cityRush: true, roster: const ['a', 'b'], playerId: 'b'), isTrue);
    });
  });
}
