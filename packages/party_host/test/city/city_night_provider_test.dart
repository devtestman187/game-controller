import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night_save.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/night_adapter.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/fake_prefs.dart';
import '../support/night_harness.dart';

/// Settings the test sets by hand, so the night starts as the test says.
final class _FixedSettings extends NightSettingsNotifier {
  _FixedSettings(this._settings);

  final NightSettings _settings;

  @override
  NightSettings build() => _settings;
}

/// A container on [prefs] whose night settings are [settings] and whose roster the test sets by hand.
({ProviderContainer container, TestRoster roster}) _cityContainer({
  required FakePrefs prefs,
  required NightSettings settings,
}) {
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightSettingsProvider.overrideWith(() => _FixedSettings(settings)),
    ],
  );
  addTearDown(container.dispose);
  return (container: container, roster: container.read(gamePlayersProvider.notifier) as TestRoster);
}

/// City Rush settings: a five-game night, as the start card sets it.
final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

/// A round's result with each of [places] as the `place` stat of its player.
RoundResult _placedRound(Map<String, int> places) => roundResult(
  points: const {},
  stats: {
    for (final MapEntry(:key, :value) in places.entries) key: {'place': value},
  },
);

/// A team round's result: [winners] won, or the round was a [draw]; no player carries a `place` stat.
RoundResult _teamRound(Set<String> winners, {bool draw = false}) =>
    RoundResult(game: 'puzzle', winners: winners, draw: draw, isTeam: true);

/// A solo round's result with each of [points] as the points of its player, and no `place` stat.
RoundResult _pointsRound(Map<String, int> points) => RoundResult(game: 'puzzle', points: points);

void main() {
  group('the City Rush night follows the party night', () {
    test('a Quick night keeps no City night', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: const NightSettings());
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      container.read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
      expect(container.read(partyNightProvider), isNotNull);
      expect(container.read(cityNightProvider), isNull);
    });

    test('a City Rush night starts with the players joined now', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      expect(container.read(cityNightProvider)!.playerIds, ['p1', 'p2', 'p3']);
      expect(container.read(cityNightProvider)!.gamesPlayed, 0);
    });

    test('a Kids City Rush night plays the Kids rules', () {
      final kidsCityRush = NightSettings.kids.copyWith(cityRush: true);
      expect(kidsCityRush.isKids, isTrue);
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: kidsCityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      expect(container.read(cityNightProvider)!.rules.placementBolts, forNight(players: 3, kids: true).placementBolts);
    });

    test('a round with places pays each place its Bolts and saves them', () {
      final prefs = FakePrefs();
      final (:container, :roster) = _cityContainer(prefs: prefs, settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(partyNightProvider.notifier).recordRound(_placedRound({'p1': 1, 'p2': 2, 'p3': 3}));
      final night = container.read(cityNightProvider)!;
      // The non-Kids placement table pays 5, 3 and 2 for places 1 to 3.
      expect([night.bolts('p1'), night.bolts('p2'), night.bolts('p3')], [5, 3, 2]);
      expect(night.gamesPlayed, 1);
      expect(CityNightSave(prefs).load(decider: NightChampionDecider())!.bolts('p1'), 5);
    });

    test('ending the night early applies the round just played', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(partyNightProvider.notifier).endNow(_placedRound({'p1': 1, 'p2': 2, 'p3': 3}));
      final night = container.read(cityNightProvider)!;
      expect(night.gamesPlayed, 1);
      expect([night.bolts('p1'), night.bolts('p2'), night.bolts('p3')], [5, 3, 2]);
    });

    test('a team game pays the winners 3 Bolts and the losers 1, doubled in the last game', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([
        nightPlayer('p1', 1, 'Mia'),
        nightPlayer('p2', 2, 'Sam'),
        nightPlayer('p3', 3, 'Ali'),
        nightPlayer('p4', 4, 'Noa'),
      ]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      for (var game = 0; game < 4; game++) {
        night.recordRound(_teamRound({'p1', 'p2'}));
      }
      final beforeLast = container.read(cityNightProvider)!;
      expect([for (final id in beforeLast.playerIds) beforeLast.bolts(id)], [12, 12, 4, 4]);
      night.recordRound(_teamRound({'p1', 'p2'}));
      final last = container.read(cityNightProvider)!;
      expect([for (final id in last.playerIds) last.bolts(id)], [18, 18, 6, 6]);
    });

    test('a team game lost by all pays everyone 1 Bolt, 2 in the last game', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([
        nightPlayer('p1', 1, 'Mia'),
        nightPlayer('p2', 2, 'Sam'),
        nightPlayer('p3', 3, 'Ali'),
        nightPlayer('p4', 4, 'Noa'),
      ]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      for (var game = 0; game < 5; game++) {
        night.recordRound(_teamRound(const {}));
      }
      final city = container.read(cityNightProvider)!;
      // Four games at 1 Bolt, then the last game doubled to 2: 4 + 2 = 6 each.
      expect([for (final id in city.playerIds) city.bolts(id)], [6, 6, 6, 6]);
    });

    test('a co-op round on one board, solved, pays each player 3 Bolts', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      night.recordRound(_teamRound({'p1', 'p2', 'p3'}));
      final city = container.read(cityNightProvider)!;
      expect([for (final id in city.playerIds) city.bolts(id)], [3, 3, 3]);
    });

    test('a co-op round on one board that ran out of time pays each player 1 Bolt, not 2 or 0', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      night.recordRound(_teamRound(const {}));
      final city = container.read(cityNightProvider)!;
      expect([for (final id in city.playerIds) city.bolts(id)], [1, 1, 1]);
    });

    test('in the last game a co-op win adds 6 Bolts each and a time-up adds 2 each', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      for (var game = 0; game < 4; game++) {
        night.recordRound(_teamRound(const {}));
      }
      final beforeWin = container.read(cityNightProvider)!;
      expect([for (final id in beforeWin.playerIds) beforeWin.bolts(id)], [4, 4, 4]);
      night.recordRound(_teamRound({'p1', 'p2', 'p3'}));
      final afterWin = container.read(cityNightProvider)!;
      expect([for (final id in afterWin.playerIds) afterWin.bolts(id)], [10, 10, 10]);

      final coOpTimeUp = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      coOpTimeUp.roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final timeUpNight = coOpTimeUp.container.read(partyNightProvider.notifier)
        ..start(length: NightLength.five, awards: threeAwards);
      for (var game = 0; game < 4; game++) {
        timeUpNight.recordRound(_teamRound(const {}));
      }
      timeUpNight.recordRound(_teamRound(const {}));
      final lastTimeUp = coOpTimeUp.container.read(cityNightProvider)!;
      expect([for (final id in lastTimeUp.playerIds) lastTimeUp.bolts(id)], [6, 6, 6]);
    });

    test('a solo round with no places ranks by points and pays 5, 3, 2 and 1', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([
        nightPlayer('p1', 1, 'Mia'),
        nightPlayer('p2', 2, 'Sam'),
        nightPlayer('p3', 3, 'Ali'),
        nightPlayer('p4', 4, 'Noa'),
      ]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      night.recordRound(_pointsRound({'p1': 30, 'p2': 20, 'p3': 10, 'p4': 5}));
      final city = container.read(cityNightProvider)!;
      expect([for (final id in city.playerIds) city.bolts(id)], [5, 3, 2, 1]);
    });

    test('a solo bumper round ranks by points, not by the order players are listed in', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([
        nightPlayer('p1', 1, 'Mia'),
        nightPlayer('p2', 2, 'Sam'),
        nightPlayer('p3', 3, 'Ali'),
        nightPlayer('p4', 4, 'Noa'),
      ]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      night.recordRound(_pointsRound({'p1': 25, 'p2': 5, 'p3': 40, 'p4': 15}));
      final city = container.read(cityNightProvider)!;
      // p3 has the most points, so 1st (5); p1 2nd (3); p4 3rd (2); p2 4th (1).
      expect([for (final id in city.playerIds) city.bolts(id)], [3, 1, 5, 2]);
    });

    test('a solo round where two players tie for first pays both 5 and the next player 2', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      night.recordRound(_pointsRound({'p1': 9, 'p2': 9, 'p3': 4}));
      final city = container.read(cityNightProvider)!;
      expect([for (final id in city.playerIds) city.bolts(id)], [5, 5, 2]);
    });

    test('a solo round where everyone ties pays everyone 5', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      night.recordRound(_pointsRound(const {}));
      final city = container.read(cityNightProvider)!;
      expect([for (final id in city.playerIds) city.bolts(id)], [5, 5, 5]);
    });

    test('a solo round with some places keeps the old rule: placed first, then the rest in listed order', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      // Only p2 has a place, so p2 is 1st (5); p1 is 2nd (3) and p3 3rd (2), though p1 has the most points.
      night.recordRound(
        RoundResult(
          game: 'puzzle',
          points: {'p1': 50},
          stats: {
            'p2': {'place': 1},
          },
        ),
      );
      final city = container.read(cityNightProvider)!;
      expect([for (final id in city.playerIds) city.bolts(id)], [3, 5, 2]);
    });

    test('lastPlaces holds the places of the last round: solo places, a team winner 1 and a loser 2, a draw 1', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      expect(container.read(cityNightProvider)!.lastPlaces, isEmpty);
      night.recordRound(_placedRound({'p1': 1, 'p2': 2, 'p3': 3}));
      expect(container.read(cityNightProvider)!.lastPlaces, {'p1': 1, 'p2': 2, 'p3': 3});
      night.recordRound(_teamRound({'p2'}));
      expect(container.read(cityNightProvider)!.lastPlaces, {'p1': 2, 'p2': 1, 'p3': 2});
      night.recordRound(_teamRound(const {}, draw: true));
      expect(container.read(cityNightProvider)!.lastPlaces, {'p1': 1, 'p2': 1, 'p3': 1});
    });

    test('a restored City night keeps the lastPlaces of its last round', () {
      final prefs = FakePrefs();
      final (:container, :roster) = _cityContainer(prefs: prefs, settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(partyNightProvider.notifier).recordRound(_placedRound({'p1': 1, 'p2': 2, 'p3': 3}));

      final restarted = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(restarted.dispose);
      expect(restarted.read(cityNightProvider)!.lastPlaces, {'p1': 1, 'p2': 2, 'p3': 3});
    });

    test('a drawn team round pays everyone 2 Bolts', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      night.recordRound(_teamRound(const {}, draw: true));
      final city = container.read(cityNightProvider)!;
      expect([for (final id in city.playerIds) city.bolts(id)], [2, 2, 2]);
    });

    test('ending the party night clears the saved City night', () {
      final prefs = FakePrefs();
      final (:container, :roster) = _cityContainer(prefs: prefs, settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(partyNightProvider.notifier).recordRound(_placedRound({'p1': 1, 'p2': 2, 'p3': 3}));
      container.read(partyNightProvider.notifier).end();
      expect(container.read(cityNightProvider), isNull);
      expect(CityNightSave(prefs).load(), isNull);
    });

    test('a container built on the same prefs resumes the saved City night', () {
      final prefs = FakePrefs();
      final (:container, :roster) = _cityContainer(prefs: prefs, settings: _cityRush);
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(partyNightProvider.notifier).recordRound(_placedRound({'p1': 1, 'p2': 2, 'p3': 3}));

      final restarted = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(restarted.dispose);
      final night = restarted.read(cityNightProvider)!;
      expect(night.gamesPlayed, 1);
      expect(night.bolts('p1'), 5);
    });

    test('a Quick night clears a City night saved before it, and a round after it changes nothing', () async {
      final prefs = FakePrefs();
      await CityNightSave(prefs).save(cityNightFor(_cityRush, ['p1', 'p2', 'p3']));
      final (:container, :roster) = _cityContainer(prefs: prefs, settings: const NightSettings());
      roster.put([nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Sam'), nightPlayer('p3', 3, 'Ali')]);
      expect(container.read(cityNightProvider), isNotNull);
      container.read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
      await pumpEventQueue();
      expect(container.read(cityNightProvider), isNull);
      expect(CityNightSave(prefs).load(), isNull);
      container.read(partyNightProvider.notifier).recordRound(_placedRound({'p1': 1, 'p2': 2, 'p3': 3}));
      await pumpEventQueue();
      expect(container.read(cityNightProvider), isNull);
      expect(CityNightSave(prefs).load(), isNull);
    });

    test('a team round won by a player who joined after the night started pays only the night\'s players', () {
      final (:container, :roster) = _cityContainer(prefs: FakePrefs(), settings: _cityRush);
      roster.put([
        nightPlayer('p1', 1, 'Mia'),
        nightPlayer('p2', 2, 'Sam'),
        nightPlayer('p3', 3, 'Ali'),
        nightPlayer('p4', 4, 'Noa'),
      ]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
      roster.put([
        nightPlayer('p1', 1, 'Mia'),
        nightPlayer('p2', 2, 'Sam'),
        nightPlayer('p3', 3, 'Ali'),
        nightPlayer('p4', 4, 'Noa'),
        nightPlayer('p5', 5, 'Eve'),
      ]);
      night.recordRound(_teamRound({'p1', 'p5'}));
      final city = container.read(cityNightProvider)!;
      expect(city.playerIds, ['p1', 'p2', 'p3', 'p4']);
      // p1 won with the night's players, so 3 Bolts; the other three lost and get 1 each. p5 has no place here.
      expect([for (final id in city.playerIds) city.bolts(id)], [3, 1, 1, 1]);
    });

    test('the City snapshot of a night has one token per player, in the night\'s player order', () {
      final night = cityNightFor(_cityRush, ['p1', 'p2', 'p3']);
      final snapshot = citySnapshot(night);
      expect([for (final token in snapshot.tokens) token.playerId], ['p1', 'p2', 'p3']);
      expect(
        [for (final token in snapshot.tokens) token.roadId],
        [for (final id in night.playerIds) night.tokenOf(id)!.roadId],
      );
    });
  });
}
