import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_seats.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;

import 'support/host_harness.dart';
import 'support/night_harness.dart';
import 'systest/opening_support.dart';
import 'systest/seating_support.dart';

/// seating58 slice 4: which games a City Rush night with 5 or more players offers (the pool, the vote and the host's
/// hand pick) and that 4 players and Quick nights keep every level.
Level _tier(String mapId) => Level.medium;

List<Variant> get _all => launchVariants(_tier);

List<Variant> _shape(Iterable<Variant> pool) => [
  for (final v in pool)
    if (v.game == VariantGame.shapeRace) v,
];

void main() {
  group('nightPoolFor', () {
    test('5 to 8 players on a City Rush night drop Easy Shape Race and keep Medium, Hard and every Bumper Round', () {
      for (var n = 5; n <= 8; n++) {
        final pool = nightPoolFor(_all, cityRush: true, rosterSize: n);
        expect([for (final v in _shape(pool)) v.tier], [Level.medium, Level.hard], reason: '$n players');
        expect(
          pool.where((v) => v.game == VariantGame.bumperRound),
          _all.where((v) => v.game == VariantGame.bumperRound),
          reason: 'Bumper Round of any level stays',
        );
        expect(pool.where((v) => v.game == VariantGame.arenaRace), _all.where((v) => v.game == VariantGame.arenaRace));
      }
    });

    test('1 to 4 players and a Quick night keep the whole pool', () {
      for (var n = 1; n <= 4; n++) {
        expect(nightPoolFor(_all, cityRush: true, rosterSize: n), _all, reason: '$n players');
      }
      for (var n = 1; n <= 8; n++) {
        expect(nightPoolFor(_all, cityRush: false, rosterSize: n), _all, reason: 'Quick night, $n players');
      }
    });

    test('an Easy-only pool at 5 players keeps no Shape Race, so Bumper Round fills it', () {
      final easyOnly = [
        for (final v in launchVariants((_) => Level.easy))
          if (v.tier == Level.easy) v,
      ];
      final pool = nightPoolFor(easyOnly, cityRush: true, rosterSize: 5);

      expect(_shape(pool), isEmpty);
      expect(pool, isNotEmpty);
      expect(pool.every((v) => v.game != VariantGame.shapeRace), isTrue);
    });
  });

  group('the night\'s picks (seeded, 12 nights of 5 rounds)', () {
    final easyShape = const Variant(game: VariantGame.shapeRace, tier: Level.easy);

    for (final kind in [NightPicker.shuffle, NightPicker.vote, NightPicker.director, NightPicker.playlist]) {
      testWidgets('${kind.name} picker at 5 players never picks Easy Shape Race', (tester) async {
        for (final seed in pickSeeds) {
          final picks = (await tester.runAsync(
            () => shufflePicks(players: 5, settings: cityRushNight, seed: seed, pickerKind: kind),
          ))!;
          expect(picks, isNot(contains(easyShape)), reason: 'seed $seed');
        }
      });
    }

    testWidgets('4 players on City Rush and 6 on a Quick night still reach Easy Shape Race', (tester) async {
      for (final (players, settings) in [(4, cityRushNight), (6, quickNight.copyWith(picker: NightPicker.shuffle))]) {
        final seen = <Variant?>{};
        for (final seed in pickSeeds) {
          seen.addAll((await tester.runAsync(() => shufflePicks(players: players, settings: settings, seed: seed)))!);
        }
        expect(seen, contains(easyShape), reason: '$players players');
      }
    });
  });

  group('the host\'s hand pick', () {
    Future<void> openHandPickWith(WidgetTester tester, {required int players, required bool cityRush}) async {
      await pumpHost(tester, screen: const StubHome());
      if (cityRush) {
        appContainer(tester)
            .read(cityNightProvider.notifier)
            .start(cityRushNight, [for (var n = 1; n <= players; n++) 'p$n']);
      }
      await openShapeRace(tester);
      expect(find.byType(ShapeRaceScreen), findsOneWidget);
    }

    testWidgets('a City Rush night of 4 players offers Easy, Medium and Hard', (tester) async {
      await openHandPickWith(tester, players: 4, cityRush: true);

      expect(levelButton(Level.easy), findsOneWidget);
      expect(levelButton(Level.medium), findsOneWidget);
    });

    testWidgets('a City Rush night of 5 to 8 players hides Easy (no card, no greyed button) and keeps Medium', (
      tester,
    ) async {
      await openHandPickWith(tester, players: 5, cityRush: true);

      expect(levelButton(Level.easy), findsNothing);
      expect(find.text('Any Easy puzzle'), findsNothing);
      expect(find.text('House'), findsNothing, reason: 'the Easy puzzles are not listed either');
      expect(levelButton(Level.medium), findsOneWidget);
    });

    testWidgets('a night with no City Rush (Quick) keeps Easy, as does no night at all', (tester) async {
      await openHandPickWith(tester, players: 6, cityRush: false);

      expect(levelButton(Level.easy), findsOneWidget);
    });
  });
}
