import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/bolts_setting.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_state.dart' show NightLength;
import 'package:party_host/src/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ids = ['p1', 'p2'];

/// Rules with build cost 4, place Bolts 9, 7, 5, 4, 3, 2, 1, 0 and save bonus 3.
CityRules _custom() =>
    withBoltsValues(CityRules.standard, tileCost: 4, placeBolts: const [9, 7, 5, 4, 3, 2, 1, 0], saveBonus: 3);

CityNight _customNight() => CityNight.start(playerIds: _ids, baseRules: _custom());

/// A saved night's JSON with the three Bolts keys set to the given values (use [_absent] to leave a key out).
const _absent = Object();

Map<String, Object?> _jsonWith({Object? cost = _absent, Object? places = _absent, Object? bonus = _absent}) {
  final json = CityNight.start(playerIds: _ids).toJson();
  void set(String key, Object? value) {
    if (identical(value, _absent)) {
      json.remove(key);
    } else {
      json[key] = value;
    }
  }

  set('tileCost', cost);
  set('placeBolts', places);
  set('saveBonus', bonus);
  return json;
}

void main() {
  group('a night keeps the Bolts values it started with across a save', () {
    test('custom values survive toJson and tryFromJson', () {
      final restored = CityNight.tryFromJson(_customNight().toJson())!;

      expect(restored.rules.tileCost, 4);
      expect(restored.rules.placementBolts, [9, 7, 5, 4, 3, 2, 1, 0]);
      expect(restored.rules.saveBonus, 3);
    });

    test('a restored night builds, pays places and saves by the custom values', () {
      final restored = CityNight.tryFromJson(_customNight().toJson())!;

      expect(restored.applyRound(const StubRoundPlacing()), {'p1': 9, 'p2': 7});
      restored.build('p1', 2);
      expect(restored.bolts('p1'), 1);
      restored.saveBolts('p2');
      expect(restored.bolts('p2'), 10);
      expect(() => restored.build('p2', 3), throwsStateError);
    });

    test('a night of five players restored keeps its own price', () {
      final five = CityNight.start(playerIds: ['a', 'b', 'c', 'd', 'e']);

      expect(five.toJson()['tileCost'], 2);
      expect(CityNight.tryFromJson(five.toJson())!.rules.tileCost, 2);
    });
  });

  group('a save without the Bolts keys is an old save', () {
    test('it loads with the standard values', () {
      final restored = CityNight.tryFromJson(_jsonWith())!;

      expect(restored.rules.tileCost, 3);
      expect(restored.rules.placementBolts, [5, 3, 2, 1, 1, 1, 1, 1]);
      expect(restored.rules.saveBonus, 2);
    });
  });

  group('bad Bolts values clamp or fall back', () {
    test('out-of-range values clamp to the setting bounds', () {
      final restored = CityNight.tryFromJson(_jsonWith(cost: 99, places: [50, -4, 2, 1, 1, 1, 1, 11], bonus: -3))!;

      expect(restored.rules.tileCost, 10);
      expect(restored.rules.placementBolts, [10, 0, 2, 1, 1, 1, 1, 10]);
      expect(restored.rules.saveBonus, 0);
      expect(CityNight.tryFromJson(_jsonWith(cost: 0, bonus: 9))!.rules.tileCost, 1);
      expect(CityNight.tryFromJson(_jsonWith(bonus: 9))!.rules.saveBonus, 5);
    });

    test('wrong-typed values and a places list of the wrong length leave the standard ones', () {
      final restored = CityNight.tryFromJson(_jsonWith(cost: '4', places: [1, 2, 3], bonus: 2.5))!;

      expect(restored.rules.tileCost, 3);
      expect(restored.rules.placementBolts, [5, 3, 2, 1, 1, 1, 1, 1]);
      expect(restored.rules.saveBonus, 2);
      final mixed = CityNight.tryFromJson(_jsonWith(places: [9, 'x', 5, 4, 3, 2, 1, 0]))!;
      expect(mixed.rules.placementBolts, [5, 3, 2, 1, 1, 1, 1, 1]);
      expect(CityNight.tryFromJson(_jsonWith(places: 'nope'))!.rules.placementBolts, [5, 3, 2, 1, 1, 1, 1, 1]);
    });
  });

  group('the setting never changes a night in progress', () {
    test('changing the setting after the start leaves a restored night alone', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(container.dispose);
      container.read(boltsSettingsProvider.notifier).setBuildCost(4);
      container.read(boltsSettingsProvider.notifier).setSaveBonus(3);
      container
          .read(cityNightProvider.notifier)
          .start(const NightSettings(length: NightLength.five, cityRush: true), _ids);
      final saved = container.read(cityNightProvider)!.toJson();

      container.read(boltsSettingsProvider.notifier).setBuildCost(1);
      container.read(boltsSettingsProvider.notifier).setSaveBonus(5);
      container.read(boltsSettingsProvider.notifier).setPlaceBolts(1, 0);
      final restored = CityNight.tryFromJson(saved)!;

      expect(restored.rules.tileCost, 4);
      expect(restored.rules.saveBonus, 3);
      expect(restored.rules.placementBolts.first, 5);
    });
  });
}
