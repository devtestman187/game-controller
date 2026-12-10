import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/bolts_setting.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_state.dart' show NightLength;
import 'package:party_host/src/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _cityRush = NightSettings(length: NightLength.five, cityRush: true);

Future<ProviderContainer> _container([Map<String, Object> stored = const {}]) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('defaults are today\'s standard rules', () {
    test('the rules built from the defaults match the standard values', () async {
      final container = await _container();
      final settings = container.read(boltsSettingsProvider);
      expect(settings.buildCost, isNull);
      expect(settings.shownBuildCost, 3);
      expect(settings.placeBolts, [5, 3, 2, 1, 1, 1, 1, 1]);
      expect(settings.saveBonus, 2);
      final rules = settings.applyTo(CityRules.standard);
      expect(rules.tileCost, 3);
      expect(rules.tileCostSmallNight, 3);
      expect(rules.tileCostLargeNight, 2);
      expect(rules.saveBonus, 2);
      expect(rules.placementBolts, [5, 3, 2, 1, 1, 1, 1, 1]);
    });

    test('a night started with the defaults pays the standard Bolts and prices', () async {
      final container = await _container();
      container.read(cityNightProvider.notifier).start(_cityRush, ['a', 'b', 'c']);
      final night = container.read(cityNightProvider)!;
      expect(night.rules.tileCost, 3);
      expect(night.applyRound(const StubRoundPlacing()), {'a': 5, 'b': 3, 'c': 2});
      night.saveBolts('a');
      expect(night.bolts('a'), 7);
      final large = CityNight.start(playerIds: ['a', 'b', 'c', 'd', 'e']);
      expect(large.rules.tileCost, 2);
    });
  });

  group('changed values reach a new night', () {
    test('a build cost of 4 changes the Build card cost and maxCount', () async {
      final container = await _container();
      container.read(boltsSettingsProvider.notifier).setBuildCost(4);
      container.read(cityNightProvider.notifier).start(_cityRush, ['a', 'b', 'c']);
      final rules = container.read(cityNightProvider)!.rules;
      expect(rules.tileCost, 4);
      final build = stopCards(
        bolts: 9,
        tileCost: rules.tileCost,
        buildCap: rules.buildCap,
        tilesLeft: 5,
        nextTileGated: false,
      ).first;
      expect(build.cost, 4);
      expect(build.maxCount, 2);
    });

    test('a set build cost applies to a large night too', () async {
      final container = await _container();
      container.read(boltsSettingsProvider.notifier).setBuildCost(5);
      container.read(cityNightProvider.notifier).start(_cityRush, ['a', 'b', 'c', 'd', 'e']);
      expect(container.read(cityNightProvider)!.rules.tileCost, 5);
    });

    test('changed place earnings change what applyRound pays', () async {
      final container = await _container();
      final notifier = container.read(boltsSettingsProvider.notifier);
      notifier.setPlaceBolts(1, 7);
      notifier.setPlaceBolts(2, 0);
      container.read(cityNightProvider.notifier).start(_cityRush, ['a', 'b', 'c']);
      final night = container.read(cityNightProvider)!;
      expect(night.applyRound(const StubRoundPlacing()), {'a': 7, 'b': 0, 'c': 2});
    });

    test('a save bonus of 3 is what a save adds', () async {
      final container = await _container();
      container.read(boltsSettingsProvider.notifier).setSaveBonus(3);
      container.read(cityNightProvider.notifier).start(_cityRush, ['a', 'b']);
      final night = container.read(cityNightProvider)!;
      night.saveBolts('a');
      expect(night.bolts('a'), 3);
    });

    test('a night started before a change keeps its old values', () async {
      final container = await _container();
      container.read(cityNightProvider.notifier).start(_cityRush, ['a', 'b', 'c']);
      final old = container.read(cityNightProvider)!;
      final notifier = container.read(boltsSettingsProvider.notifier);
      notifier.setBuildCost(9);
      notifier.setPlaceBolts(1, 10);
      notifier.setSaveBonus(5);
      expect(old.rules.tileCost, 3);
      expect(old.rules.saveBonus, 2);
      expect(old.applyRound(const StubRoundPlacing()), {'a': 5, 'b': 3, 'c': 2});
      container.read(cityNightProvider.notifier).start(_cityRush, ['a', 'b', 'c']);
      final fresh = container.read(cityNightProvider)!;
      expect(fresh.rules.tileCost, 9);
      expect(fresh.rules.saveBonus, 5);
      expect(fresh.applyRound(const StubRoundPlacing()), {'a': 10, 'b': 3, 'c': 2});
    });
  });

  group('storage', () {
    test('a change is kept by the next container on the same prefs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
      first.read(boltsSettingsProvider.notifier).setBuildCost(6);
      first.read(boltsSettingsProvider.notifier).setPlaceBolts(4, 3);
      first.read(boltsSettingsProvider.notifier).setSaveBonus(1);
      first.dispose();
      final second = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(second.dispose);
      final settings = second.read(boltsSettingsProvider);
      expect(settings.buildCost, 6);
      expect(settings.placeBolts, [5, 3, 2, 3, 1, 1, 1, 1]);
      expect(settings.saveBonus, 1);
    });

    test('stored values out of range are clamped when read', () async {
      final container = await _container({
        'bolts.buildCost': 99,
        'bolts.place1': 50,
        'bolts.place2': -3,
        'bolts.saveBonus': 9,
      });
      final settings = container.read(boltsSettingsProvider);
      expect(settings.buildCost, 10);
      expect(settings.placeBolts.take(3), [10, 0, 2]);
      expect(settings.saveBonus, 5);
      final low = await _container({'bolts.buildCost': 0, 'bolts.saveBonus': -1});
      expect(low.read(boltsSettingsProvider).buildCost, 1);
      expect(low.read(boltsSettingsProvider).saveBonus, 0);
    });

    test('setters clamp to the bounds', () async {
      final container = await _container();
      final notifier = container.read(boltsSettingsProvider.notifier);
      notifier.setBuildCost(0);
      expect(container.read(boltsSettingsProvider).buildCost, 1);
      notifier.setBuildCost(11);
      expect(container.read(boltsSettingsProvider).buildCost, 10);
      notifier.setPlaceBolts(3, 11);
      expect(container.read(boltsSettingsProvider).placeBolts[2], 10);
      notifier.setPlaceBolts(3, -1);
      expect(container.read(boltsSettingsProvider).placeBolts[2], 0);
      notifier.setSaveBonus(6);
      expect(container.read(boltsSettingsProvider).saveBonus, 5);
    });

    test('reset restores the defaults in state and in the prefs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(container.dispose);
      final notifier = container.read(boltsSettingsProvider.notifier);
      notifier.setBuildCost(7);
      notifier.setPlaceBolts(1, 9);
      notifier.setSaveBonus(4);
      notifier.resetToDefaults();
      final settings = container.read(boltsSettingsProvider);
      expect(settings.buildCost, isNull);
      expect(settings.placeBolts, [5, 3, 2, 1, 1, 1, 1, 1]);
      expect(settings.saveBonus, 2);
      expect(prefs.getKeys().where((key) => key.startsWith('bolts.')), isEmpty);
    });
  });
}
