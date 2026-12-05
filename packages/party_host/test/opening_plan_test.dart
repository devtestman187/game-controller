import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';

List<String> _ids(int n) => [for (var i = 1; i <= n; i++) 'p$i'];

CityNight _night(int n, {bool kids = false}) => CityNight.start(playerIds: _ids(n), kids: kids);

OpeningPlan _plan(int n, {bool long = true, bool kids = false, VariantGame? game = VariantGame.shapeRace}) =>
    OpeningPlan.from(
      night: _night(n, kids: kids),
      kids: kids,
      long: long,
      gameOne: game,
    );

void main() {
  group('beats and seconds', () {
    test('the long opening is four beats of 4, 6, 5 and 5 seconds, 20 in all', () {
      final plan = _plan(4);
      expect(plan.long, isTrue);
      expect(plan.beats, [
        OpeningBeat.meetTheCity,
        OpeningBeat.findYourSpot,
        OpeningBeat.theGoal,
        OpeningBeat.howBolts,
      ]);
      expect([for (final beat in plan.beats) beat.seconds], [4, 6, 5, 5]);
      expect(plan.totalSeconds, 20);
    });

    test('the short opening is one frame of 8 seconds', () {
      final plan = _plan(4, long: false);
      expect(plan.long, isFalse);
      expect(plan.beats, [OpeningBeat.shortFrame]);
      expect(plan.totalSeconds, 8);
    });
  });

  group('roster', () {
    for (final n in [1, 2, 4, 5, 8]) {
      test('$n players sit in seat order, one road each', () {
        final plan = _plan(n);
        expect(plan.playerCount, n);
        expect([for (final p in plan.players) p.playerId], _ids(n));
        expect([for (final p in plan.players) p.seat], [for (var i = 0; i < n; i++) i]);
        expect({for (final p in plan.players) p.roadId}.length, n);
        expect(plan.solo, n == 1);
        expect(plan.hasLanes, n >= 5);
      });
    }

    test('seats 0-3 are the corners and 4-7 their lanes, with their district names', () {
      final plan = _plan(8);
      expect(
        [for (final p in plan.players) p.roadId],
        [
          'cog-hill',
          'candy-harbour',
          'pepper-park',
          'lantern-ridge',
          'cog-hill-lane',
          'candy-harbour-lane',
          'pepper-park-lane',
          'lantern-ridge-lane',
        ],
      );
      expect(
        [for (final p in plan.players) p.district],
        [
          'Cog Hill',
          'Candy Harbor',
          'Pepper Park',
          'Lantern Ridge',
          'Cog Hill Lane',
          'Candy Harbor Lane',
          'Pepper Park Lane',
          'Lantern Ridge Lane',
        ],
      );
    });
  });

  group('rules numbers', () {
    test('the price is 3 at 1-4 players and 2 at 5-8, from the rules', () {
      for (final n in [1, 2, 3, 4]) {
        expect(_plan(n).price, 3, reason: '$n players');
      }
      for (final n in [5, 6, 7, 8]) {
        expect(_plan(n).price, 2, reason: '$n players');
      }
      expect(_plan(4).price, forNight(players: 4).tileCost);
      expect(_plan(5).price, forNight(players: 5).tileCost);
    });

    test('games and the last-game multiplier come from the rules', () {
      final plan = _plan(4);
      expect(plan.games, CityRules.standard.nightGames);
      expect(plan.games, 5);
      expect(plan.lastGameMultiplier, CityRules.standard.lastGameMultiplier);
      expect(plan.lastGameMultiplier, 2);
    });

    test('Kids is carried from the settings', () {
      expect(_plan(3, kids: true).kids, isTrue);
      expect(_plan(3).kids, isFalse);
    });
  });

  group('game 1 and pay boxes', () {
    test('Shape Race with 2 to 4 players has team boxes, 3 and 1 from the team rules', () {
      for (final n in [2, 3, 4]) {
        final plan = _plan(n);
        expect(plan.gameName, 'Shape Race');
        expect(plan.pay, OpeningPay.team, reason: '$n players');
        expect(plan.winnerBolts, teamWinnerBolts);
        expect(plan.winnerBolts, 3);
        expect(plan.loserBolts, teamLoserBolts);
        expect(plan.loserBolts, 1);
        expect(plan.soloBolts, isNull);
      }
    });

    test('Shape Race alone has the solo box, the place-1 Bolts from the rules', () {
      final plan = _plan(1);
      expect(plan.pay, OpeningPay.solo);
      expect(plan.soloBolts, CityRules.standard.placementBolts.first);
      expect(plan.soloBolts, 5);
      expect(plan.winnerBolts, isNull);
      expect(plan.loserBolts, isNull);
    });

    test('Shape Race with 5 to 8 players has team boxes: every Shape Race seats the roster, price 2', () {
      for (final n in [5, 6, 7, 8]) {
        final plan = _plan(n);
        expect(plan.gameName, 'Shape Race');
        expect(plan.pay, OpeningPay.team, reason: '$n players');
        expect(plan.winnerBolts, teamWinnerBolts, reason: '$n players');
        expect(plan.loserBolts, teamLoserBolts, reason: '$n players');
        expect(plan.soloBolts, isNull);
        expect(plan.price, 2, reason: '$n players pay 2 Bolts a tile');
      }
    });

    test('Bumper Round as game 1 has a name and no boxes, at 1 to 8 players', () {
      for (final n in [1, 4, 5, 6, 7, 8]) {
        final plan = _plan(n, game: VariantGame.bumperRound);
        expect(plan.gameName, 'Bumper Round');
        expect(plan.pay, OpeningPay.none, reason: '$n players');
      }
    });

    test('Arena Race as game 1 has a name and no boxes', () {
      final plan = _plan(3, game: VariantGame.arenaRace);
      expect(plan.gameName, 'Arena Race');
      expect(plan.pay, OpeningPay.none);
    });

    test('game 1 unknown has no name and no boxes', () {
      for (final n in [1, 2, 4, 8]) {
        final plan = _plan(n, game: null);
        expect(plan.gameName, isNull, reason: '$n players');
        expect(plan.pay, OpeningPay.none, reason: '$n players');
        expect(plan.winnerBolts, isNull);
        expect(plan.soloBolts, isNull);
      }
    });
  });

  group('frozen at the start', () {
    test('a roster change after the start does not change the plan', () {
      final ids = _ids(4);
      final night = CityNight.start(playerIds: ids);
      final plan = OpeningPlan.from(night: night, kids: false, long: true, gameOne: VariantGame.shapeRace);
      ids
        ..add('p5')
        ..remove('p1');
      night.setAbsent('p2', true);
      expect(plan.playerCount, 4);
      expect([for (final p in plan.players) p.playerId], _ids(4));
      expect(plan.price, 3);
      expect(plan.pay, OpeningPay.team);
      expect(plan.hasLanes, isFalse);
    });

    test('the players list cannot be changed', () {
      final plan = _plan(2);
      expect(() => plan.players.add(plan.players.first), throwsUnsupportedError);
    });
  });
}
