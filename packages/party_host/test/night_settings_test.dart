import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:puzzle_game/puzzle_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The prefs key the night's settings are saved under.
const _key = 'party_night_settings_v1';

/// A valid saved form of the defaults, for the tests that break one field of it.
Map<String, Object?> _validJson() => const NightSettings().toJson();

/// The saved preferences, empty, as a test starts with.
Future<SharedPreferences> _emptyPrefs() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

/// A container whose settings are kept on [prefs]; disposed when the test ends.
ProviderContainer _containerOver(SharedPreferences prefs) {
  final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('NightSettings', () {
    test('the defaults: three rounds, every game, easy to hard, Chaos off, lively cat, director picks', () {
      const settings = NightSettings();
      expect(settings.length, NightLength.three);
      expect(settings.pool, isEmpty);
      expect(settings.difficultyMin, Level.easy);
      expect(settings.difficultyMax, Level.hard);
      expect(settings.chaos, Chaos.off);
      expect(settings.cat, CatPreset.lively);
      expect(settings.timerScale, 1.0);
      expect(settings.picker, NightPicker.director);
      expect(settings.isKids, isFalse);
    });

    test('a changed night reads back equal after a JSON round trip, with the pool sorted', () {
      const changed = NightSettings(
        length: NightLength.five,
        pool: {'house', 'cat'},
        difficultyMin: Level.medium,
        chaos: Chaos.party,
        cat: CatPreset.wild,
        timerScale: 2.0,
        picker: NightPicker.vote,
      );
      expect(changed.toJson()['pool'], ['cat', 'house']);
      final back = NightSettings.tryFromJson(jsonDecode(jsonEncode(changed.toJson())));
      expect(back, changed);
    });

    test('Kids survives a JSON round trip and still reads as Kids', () {
      final back = NightSettings.tryFromJson(jsonDecode(jsonEncode(NightSettings.kids.toJson())));
      expect(back, NightSettings.kids);
      expect(back!.isKids, isTrue);
    });

    test('a Kids night saved with the host picker still reads as Kids', () {
      final saved = NightSettings.kids.copyWith(picker: NightPicker.host);
      expect(saved.isKids, isTrue);
      expect(saved.copyWith(chaos: Chaos.off).isKids, isFalse);
    });

    test('Kids is pinned: three rounds, easy to easy, Chaos little, a calm cat, timers at 1.5, director picks', () {
      const kids = NightSettings.kids;
      expect(kids.length, NightLength.three);
      expect(kids.pool, isEmpty);
      expect(kids.difficultyMin, Level.easy);
      expect(kids.difficultyMax, Level.easy);
      expect(kids.chaos, Chaos.little);
      expect(kids.cat, CatPreset.calm);
      expect(kids.timerScale, 1.5);
      expect(kids.picker, NightPicker.director);
      expect(kids.copyWith(timerScale: 1.0).isKids, isFalse);
    });

    test('City Rush is off by default, and a save from before City Rush reads as off', () {
      expect(const NightSettings().cityRush, isFalse);
      final older = _validJson()..remove('cityRush');
      final back = NightSettings.tryFromJson(older);
      expect(back, isNotNull, reason: 'a save with no cityRush key still loads');
      expect(back!.cityRush, isFalse);
      expect(back, const NightSettings());
    });

    test('City Rush survives a JSON round trip and is saved as cityRush true', () {
      final cityRush = const NightSettings().copyWith(cityRush: true);
      expect(cityRush.toJson()['cityRush'], isTrue);
      final back = NightSettings.tryFromJson(jsonDecode(jsonEncode(cityRush.toJson())));
      expect(back, cityRush);
      expect(back!.cityRush, isTrue);
      expect(
        back,
        isNot(const NightSettings(length: NightLength.five)),
        reason: 'City Rush is not a plain five rounds',
      );
    });

    test('a cityRush that is not a bool gives null, and a City Rush save with three rounds reads as five', () {
      expect(NightSettings.tryFromJson({..._validJson(), 'cityRush': 'yes'}), isNull);
      expect(NightSettings.tryFromJson({..._validJson(), 'cityRush': 1}), isNull);
      final saved = NightSettings.tryFromJson({..._validJson(), 'cityRush': true, 'length': 'three'});
      expect(saved!.length, NightLength.five, reason: 'City Rush is five games only');
    });

    test('City Rush forces five rounds, and a length asked for while it is on keeps five', () {
      const quick = NightSettings();
      expect(quick.copyWith(cityRush: true).length, NightLength.five);
      expect(quick.copyWith(cityRush: true).copyWith(length: NightLength.three).length, NightLength.five);
      expect(
        quick.copyWith(cityRush: true).copyWith(cityRush: false, length: NightLength.three).length,
        NightLength.three,
      );
      expect(quick.copyWith(length: NightLength.five).copyWith(cityRush: false).length, NightLength.five);
    });

    test('a Kids night can be City Rush and still reads as Kids; a Kids night with five rounds does not', () {
      final kidsCityRush = NightSettings.kids.copyWith(cityRush: true);
      expect(kidsCityRush.length, NightLength.five);
      expect(kidsCityRush.isKids, isTrue);
      expect(kidsCityRush.copyWith(cityRush: false).isKids, isFalse, reason: 'five rounds is not the Kids length');
      expect(NightSettings.kids.copyWith(length: NightLength.five).isKids, isFalse);
    });

    test('a City Rush night built with three rounds throws, since City Rush is five games only', () {
      final lengthsAsked = [NightLength.three];
      expect(() => NightSettings(length: lengthsAsked.first, cityRush: true), throwsA(isA<AssertionError>()));
    });

    test('garbage, a wrong type, an unknown name, min above max and a timer out of range give null', () {
      final bad = <Object?>[
        null,
        'x',
        [1, 2],
        {},
        {..._validJson(), 'length': 3},
        {..._validJson(), 'length': 'ten'},
        {..._validJson(), 'chaos': 'wild'},
        {..._validJson(), 'difficultyMin': 'hard', 'difficultyMax': 'easy'},
        {..._validJson(), 'timerScale': 5.0},
        {..._validJson(), 'timerScale': 0.5},
        {..._validJson(), 'timerScale': 'fast'},
        {..._validJson(), 'timerScale': double.nan},
        {..._validJson(), 'pool': 'house'},
        {
          ..._validJson(),
          'pool': [1],
        },
      ];
      for (final json in bad) {
        expect(NightSettings.tryFromJson(json), isNull, reason: '$json');
      }
    });

    test('update saves the settings, and a new container reads them back', () async {
      const changed = NightSettings(length: NightLength.five, picker: NightPicker.shuffle);
      final prefs = await _emptyPrefs();
      final first = _containerOver(prefs);
      first.read(nightSettingsProvider.notifier).update(changed);
      expect(first.read(nightSettingsProvider), changed);
      await pumpEventQueue();
      expect(prefs.getString(_key), isNotNull);

      final second = _containerOver(prefs);
      expect(second.read(nightSettingsProvider), changed);
    });

    test('useKids gives the Kids preset and saves it', () async {
      final prefs = await _emptyPrefs();
      final container = _containerOver(prefs);
      container.read(nightSettingsProvider.notifier).useKids();
      expect(container.read(nightSettingsProvider).isKids, isTrue);
      await pumpEventQueue();

      expect(_containerOver(prefs).read(nightSettingsProvider), NightSettings.kids);
    });

    test('useKids keeps City Rush on: a Kids City Rush night is five games and still Kids', () async {
      final prefs = await _emptyPrefs();
      final container = _containerOver(prefs);
      container.read(nightSettingsProvider.notifier).update(const NightSettings().copyWith(cityRush: true));
      container.read(nightSettingsProvider.notifier).useKids();
      final settings = container.read(nightSettingsProvider);
      expect(settings.cityRush, isTrue, reason: 'the Kids tap keeps the City Rush night type');
      expect(settings.length, NightLength.five);
      expect(settings.isKids, isTrue);
      await pumpEventQueue();

      final saved = _containerOver(prefs).read(nightSettingsProvider);
      expect(saved.cityRush, isTrue, reason: 'the saved night is still City Rush');
      expect(saved.isKids, isTrue);
    });

    test('useKids on a Quick night stays Quick: three rounds, not City Rush, and Kids', () async {
      final prefs = await _emptyPrefs();
      final container = _containerOver(prefs);
      container.read(nightSettingsProvider.notifier).useKids();
      final settings = container.read(nightSettingsProvider);
      expect(settings.cityRush, isFalse);
      expect(settings.length, NightLength.three);
      expect(settings.isKids, isTrue);
    });

    test('a saved host picker stays host: only a night with no saved picker takes the director default', () async {
      SharedPreferences.setMockInitialValues({
        _key: jsonEncode({..._validJson(), 'picker': NightPicker.host.name}),
      });
      final prefs = await SharedPreferences.getInstance();
      expect(_containerOver(prefs).read(nightSettingsProvider).picker, NightPicker.host);

      final withoutPicker = {..._validJson()}..remove('picker');
      SharedPreferences.setMockInitialValues({_key: jsonEncode(withoutPicker)});
      final older = await SharedPreferences.getInstance();
      expect(_containerOver(older).read(nightSettingsProvider).picker, NightPicker.director);
    });

    test('a broken saved string loads the defaults and is removed', () async {
      SharedPreferences.setMockInitialValues({_key: '{"length":'});
      final prefs = await SharedPreferences.getInstance();
      final container = _containerOver(prefs);
      expect(container.read(nightSettingsProvider), const NightSettings());
      await pumpEventQueue();
      expect(prefs.containsKey(_key), isFalse);
    });

    test('the rally defaults: five laps and light steering help', () {
      const settings = NightSettings();
      expect(settings.rallyLaps, 5);
      expect(settings.steeringHelp, RallySteeringHelp.light);
    });

    test('the Kids preset races three laps with strong steering help, and changing the laps is not Kids', () {
      expect(NightSettings.kids.rallyLaps, 3);
      expect(NightSettings.kids.steeringHelp, RallySteeringHelp.strong);
      expect(NightSettings.kids.copyWith(rallyLaps: 5).isKids, isFalse);
    });

    test('rally laps and steering help survive a JSON round trip', () {
      const changed = NightSettings(rallyLaps: 4, steeringHelp: RallySteeringHelp.off);
      final back = NightSettings.tryFromJson(jsonDecode(jsonEncode(changed.toJson())));
      expect(back, changed);
      expect(back!.rallyLaps, 4);
      expect(back.steeringHelp, RallySteeringHelp.off);
    });

    test('a save from before the rally settings reads as five laps and light steering help', () {
      final older = _validJson()
        ..remove('rallyLaps')
        ..remove('steeringHelp');
      final back = NightSettings.tryFromJson(older);
      expect(back, isNotNull, reason: 'a save with no rally keys still loads');
      expect(back!.rallyLaps, 5);
      expect(back.steeringHelp, RallySteeringHelp.light);
    });

    test('rally laps must be 3, 4 or 5, and steering help must be off, light or strong', () {
      final bad = <Object?>[2, 6, '4', null];
      for (final laps in bad) {
        expect(NightSettings.tryFromJson({..._validJson(), 'rallyLaps': laps}), isNull, reason: 'laps $laps');
      }
      expect(NightSettings.tryFromJson({..._validJson(), 'steeringHelp': 'medium'}), isNull);
    });

    test('Drift has three choices, Normal by default and on the Kids preset', () {
      expect(RallyDrift.values, [RallyDrift.quick, RallyDrift.normal, RallyDrift.slow]);
      expect(const NightSettings().drift, RallyDrift.normal);
      expect(NightSettings.kids.drift, RallyDrift.normal);
      expect(NightSettings.kids.isKids, isTrue);
      expect(
        NightSettings.kids.copyWith(drift: RallyDrift.slow).isKids,
        isFalse,
        reason: 'a changed Drift is not Kids',
      );
    });

    test('Drift survives a JSON round trip, and its saved name is the choice name', () {
      const changed = NightSettings(drift: RallyDrift.slow);
      expect(changed.toJson()['drift'], 'slow');
      final back = NightSettings.tryFromJson(jsonDecode(jsonEncode(changed.toJson())));
      expect(back, changed);
      expect(back!.drift, RallyDrift.slow);
      expect(const NightSettings(drift: RallyDrift.quick), isNot(const NightSettings()));
    });

    test('a save with no Drift reads as Normal, and an unknown Drift is broken', () {
      final older = _validJson()..remove('drift');
      final back = NightSettings.tryFromJson(older);
      expect(back, isNotNull, reason: 'a save from before Drift still loads');
      expect(back!.drift, RallyDrift.normal);
      expect(NightSettings.tryFromJson({..._validJson(), 'drift': 'fast'}), isNull);
    });

    test('the store writes the Drift choice and reads it back', () async {
      final prefs = await _emptyPrefs();
      await NightSettingsStore(prefs).save(const NightSettings(drift: RallyDrift.quick));
      expect(NightSettingsStore(prefs).load().drift, RallyDrift.quick);
    });

    test('the store writes the rally settings and reads them back', () async {
      final prefs = await _emptyPrefs();
      const changed = NightSettings(rallyLaps: 3, steeringHelp: RallySteeringHelp.strong);
      await NightSettingsStore(prefs).save(changed);
      final read = NightSettingsStore(prefs).load();
      expect(read, changed);
      expect(read.rallyLaps, 3);
      expect(read.steeringHelp, RallySteeringHelp.strong);
    });

    test('Car speed has 17 choices, 1x by default and on the Kids preset', () {
      expect(rallySpeedChoices, [
        1.0, 1.25, 1.5, 1.75, 2.0, 2.25, 2.5, 2.75, 3.0, //
        3.25, 3.5, 3.75, 4.0, 4.25, 4.5, 4.75, 5.0,
      ]);
      expect(const NightSettings().rallySpeed, 1.0);
      expect(NightSettings.kids.rallySpeed, 1.0);
      expect(NightSettings.kids.isKids, isTrue);
    });

    test('Car speed survives a JSON round trip, an old save reads as 1x, and a speed off the choices is broken', () {
      const changed = NightSettings(rallySpeed: 1.75);
      expect(changed.toJson()['rallySpeed'], 1.75);
      final back = NightSettings.tryFromJson(jsonDecode(jsonEncode(changed.toJson())));
      expect(back, changed);
      expect(back!.rallySpeed, 1.75);
      final older = _validJson()..remove('rallySpeed');
      expect(NightSettings.tryFromJson(older)!.rallySpeed, 1.0, reason: 'a save from before Car speed loads 1x');
      expect(NightSettings.tryFromJson({..._validJson(), 'rallySpeed': 3.0})!.rallySpeed, 3.0);
      expect(NightSettings.tryFromJson({..._validJson(), 'rallySpeed': 'fast'})!.rallySpeed, 1.0);
    });

    test('Car speed 5x and 3.25x survive a JSON round trip', () {
      for (final speed in [5.0, 3.25]) {
        final changed = NightSettings(rallySpeed: speed);
        final back = NightSettings.tryFromJson(jsonDecode(jsonEncode(changed.toJson())));
        expect(back, changed);
        expect(back!.rallySpeed, speed);
      }
    });

    test('saves made at 1.25x to 2x still load', () {
      for (final speed in [1.25, 1.5, 1.75, 2.0]) {
        expect(NightSettings.tryFromJson({..._validJson(), 'rallySpeed': speed})!.rallySpeed, speed);
      }
    });

    test('a bad saved Car speed reads as 1x and every other setting is kept', () {
      const changed = NightSettings(rallyLaps: 3, drift: RallyDrift.slow, timerScale: 2.0, rallySpeed: 4.0);
      for (final bad in <Object?>[5.5, 0.5, 'fast']) {
        final back = NightSettings.tryFromJson({...changed.toJson(), 'rallySpeed': bad});
        expect(back, isNotNull, reason: '$bad');
        expect(back!.rallySpeed, 1.0, reason: '$bad');
        expect(back, const NightSettings(rallyLaps: 3, drift: RallyDrift.slow, timerScale: 2.0), reason: '$bad');
      }
      final none = {...changed.toJson()}..remove('rallySpeed');
      expect(NightSettings.tryFromJson(none)!.rallySpeed, 1.0);
    });

    test('NightSetupText.speedName names all 17 speeds', () {
      const names = [
        '1x', '1.25x', '1.5x', '1.75x', '2x', '2.25x', '2.5x', '2.75x', '3x', //
        '3.25x', '3.5x', '3.75x', '4x', '4.25x', '4.5x', '4.75x', '5x',
      ];
      expect(rallySpeedChoices.length, 17);
      for (var i = 0; i < 17; i++) {
        expect(NightSetupText.speedName(1.0 + i * 0.25), names[i]);
      }
    });

    test('the store writes the Car speed and reads it back', () async {
      final prefs = await _emptyPrefs();
      await NightSettingsStore(prefs).save(const NightSettings(rallySpeed: 1.5));
      expect(NightSettingsStore(prefs).load().rallySpeed, 1.5);
    });

    test('Car size has six choices, 100% to 50%, and 100% by default and on the Kids preset', () {
      expect(rallyCarSizeChoices, [1.0, 0.9, 0.8, 0.7, 0.6, 0.5]);
      expect(const NightSettings().rallyCarSize, 1.0);
      expect(NightSettings.kids.rallyCarSize, 1.0);
      expect(NightSettings.kids.isKids, isTrue);
    });

    test('Car size survives a JSON round trip, an old save reads as 100%, and a bad one reads as 100%', () {
      const changed = NightSettings(rallyCarSize: 0.7);
      expect(changed.toJson()['rallyCarSize'], 0.7);
      final back = NightSettings.tryFromJson(jsonDecode(jsonEncode(changed.toJson())));
      expect(back, changed);
      expect(back!.rallyCarSize, 0.7);
      final older = _validJson()..remove('rallyCarSize');
      expect(NightSettings.tryFromJson(older)!.rallyCarSize, 1.0, reason: 'a save from before Car size loads 100%');
      expect(NightSettings.tryFromJson({..._validJson(), 'rallyCarSize': 0.5})!.rallyCarSize, 0.5);
      const kept = NightSettings(rallyLaps: 3, drift: RallyDrift.slow, timerScale: 2.0, rallySpeed: 4.0);
      const withSize = NightSettings(
        rallyLaps: 3,
        drift: RallyDrift.slow,
        timerScale: 2.0,
        rallySpeed: 4.0,
        rallyCarSize: 0.7,
      );
      for (final bad in <Object?>[0.55, 0.4, 1.5, 'small']) {
        final read = NightSettings.tryFromJson({...withSize.toJson(), 'rallyCarSize': bad});
        expect(read, isNotNull, reason: '$bad');
        expect(read!.rallyCarSize, 1.0, reason: '$bad');
        expect(read, kept, reason: '$bad');
      }
    });

    test('Car size is kept by copyWith, and a 70% night is not Kids', () {
      expect(const NightSettings().copyWith(rallyCarSize: 0.6).rallyCarSize, 0.6);
      expect(const NightSettings(rallyCarSize: 0.5).copyWith(rallyLaps: 3).rallyCarSize, 0.5);
      expect(const NightSettings(rallyCarSize: 0.7), isNot(const NightSettings()));
      expect(const NightSettings(rallyCarSize: 0.7).isKids, isFalse);
    });

    test('NightSetupText names Car size and its six sizes as whole percents', () {
      expect(NightSetupText.carSize, 'Car size');
      const names = ['100%', '90%', '80%', '70%', '60%', '50%'];
      for (var i = 0; i < 6; i++) {
        expect(NightSetupText.carSizeName(1.0 - i * 0.1), names[i]);
      }
    });
  });
}
