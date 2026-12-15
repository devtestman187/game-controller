import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A container over the prefs a device saved, as the app's `main()` makes one.
Future<ProviderContainer> containerWith(Map<String, Object> saved, {List<Override> overrides = const []}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs), ...overrides]);
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('a fresh device looks Auto, with effects on', () async {
    final container = await containerWith({});
    final settings = container.read(lookSettingsProvider);
    expect(settings.choice, LookChoice.auto);
    expect(settings.effects, isTrue);
  });

  test('a saved Night with effects off reads back', () async {
    final container = await containerWith({'look.choice': 'night', 'look.effects': false});
    final settings = container.read(lookSettingsProvider);
    expect(settings.choice, LookChoice.night);
    expect(settings.effects, isFalse);
  });

  test('an unknown saved name reads as Auto', () async {
    final container = await containerWith({'look.choice': 'sepia'});
    expect(container.read(lookSettingsProvider).choice, LookChoice.auto);
  });

  test('a change is saved under the look keys, and a new container reads it back', () async {
    final container = await containerWith({});
    final notifier = container.read(lookSettingsProvider.notifier);
    notifier.setChoice(LookChoice.night);
    notifier.setEffects(false);
    final prefs = container.read(prefsProvider);
    expect(prefs.getString('look.choice'), 'night');
    expect(prefs.getBool('look.effects'), isFalse);

    // The app's next launch: a container over the same prefs.
    final again = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(again.dispose);
    expect(again.read(lookSettingsProvider).choice, LookChoice.night);
    expect(again.read(lookSettingsProvider).effects, isFalse);
  });

  test('a fresh device maps Mix', () async {
    final container = await containerWith({});
    expect(container.read(lookSettingsProvider).mapTime, MapTime.mix);
  });

  test('a saved Day reads back, and a bad stored Map value reads Mix', () async {
    final day = await containerWith({'look.mapTime': 'day'});
    expect(day.read(lookSettingsProvider).mapTime, MapTime.day);

    final bad = await containerWith({'look.mapTime': 'dusk'});
    expect(bad.read(lookSettingsProvider).mapTime, MapTime.mix);
  });

  test('a Map change is saved under look.mapTime, and a new container reads it back', () async {
    final container = await containerWith({});
    container.read(lookSettingsProvider.notifier).setMapTime(MapTime.night);
    final prefs = container.read(prefsProvider);
    expect(prefs.getString('look.mapTime'), 'night');

    final again = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(again.dispose);
    expect(again.read(lookSettingsProvider).mapTime, MapTime.night);
  });

  test('New houses is off on a fresh device, and a saved on reads back', () async {
    final fresh = await containerWith({});
    expect(fresh.read(lookSettingsProvider).newHouses, isFalse);

    final saved = await containerWith({'look.newHouses': true});
    expect(saved.read(lookSettingsProvider).newHouses, isTrue);
  });

  test('a New houses change is saved under look.newHouses, and a new container reads it back', () async {
    final container = await containerWith({});
    container.read(lookSettingsProvider.notifier).setNewHouses(true);
    final prefs = container.read(prefsProvider);
    expect(prefs.getBool('look.newHouses'), isTrue);

    final again = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(again.dispose);
    expect(again.read(lookSettingsProvider).newHouses, isTrue);
  });

  test('copyWith and == cover New houses', () {
    const off = LookSettings();
    expect(off.newHouses, isFalse);
    expect(off.copyWith(newHouses: true).newHouses, isTrue);
    expect(off.copyWith(newHouses: true).copyWith(newHouses: false), off);
    expect(const LookSettings(newHouses: true), isNot(off));
    expect(const LookSettings(newHouses: true), const LookSettings(newHouses: true));
    expect(const LookSettings(newHouses: true).hashCode, const LookSettings(newHouses: true).hashCode);
  });
}
