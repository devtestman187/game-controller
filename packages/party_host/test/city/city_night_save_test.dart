import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_night_save.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/champion.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The prefs key the City Rush night is saved under.
const _key = 'party_city_night_v1';

/// The ids of [count] players, `p1` first: the slot order a night starts them in.
List<String> _players(int count) => [for (var slot = 1; slot <= count; slot++) 'p$slot'];

/// A [ChampionDecider] that names the same single champion whatever the entries are.
final class _FixedDecider implements ChampionDecider {
  const _FixedDecider(this._champion);

  final String _champion;

  @override
  Set<String> decideChampions(List<CityChampionEntry> entries) => {_champion};

  @override
  ChampionResult decide(List<CityChampionEntry> entries) =>
      ChampionResult(ids: decideChampions(entries), decidedBy: ChampionStep.plazaDistance);
}

void main() {
  group('CityNightSave', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('the decider given to load names the champions of the loaded night', () async {
      final prefs = await SharedPreferences.getInstance();
      await CityNightSave(prefs).save(CityNight.start(playerIds: _players(2)));

      final loaded = CityNightSave(prefs).load(decider: const _FixedDecider('p2'));

      expect(loaded!.champions(), {'p2'});
    });

    test('a saved night loads back with its Bolts', () async {
      final prefs = await SharedPreferences.getInstance();
      final night = CityNight.start(playerIds: _players(2));
      night.applyRound(const StubRoundPlacing());

      await CityNightSave(prefs).save(night);
      final loaded = CityNightSave(prefs).load();

      expect(loaded, isNotNull);
      expect(loaded!.bolts('p1'), 5);
      expect(loaded.bolts('p2'), 3);
    });

    test('clear forgets the saved night', () async {
      final prefs = await SharedPreferences.getInstance();
      await CityNightSave(prefs).save(CityNight.start(playerIds: _players(2)));

      await CityNightSave(prefs).clear();

      expect(prefs.getString(_key), isNull);
      expect(CityNightSave(prefs).load(), isNull);
    });

    test('nothing saved loads as null and leaves prefs alone', () async {
      final prefs = await SharedPreferences.getInstance();

      expect(CityNightSave(prefs).load(), isNull);
      expect(prefs.getString(_key), isNull);
    });

    test('a corrupt save loads as null and is cleared', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, '{not json');

      expect(CityNightSave(prefs).load(), isNull);
      expect(prefs.getString(_key), isNull);
    });

    test('a night with every game played is kept, for its last stop, until clear ends it', () async {
      final prefs = await SharedPreferences.getInstance();
      final night = CityNight.start(playerIds: _players(2));
      for (var game = 0; game < CityRules.standard.nightGames; game++) {
        night.applyRound(const StubRoundPlacing());
      }
      await CityNightSave(prefs).save(night);

      final loaded = CityNightSave(prefs).load();
      expect(loaded!.gamesPlayed, CityRules.standard.nightGames);
      expect(prefs.getString(_key), isNotNull);

      await CityNightSave(prefs).clear();
      expect(CityNightSave(prefs).load(), isNull);
    });
  });
}
