import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:rally_game/rally_game.dart' hide rallySceneryKeys;
import 'package:shared_preferences/shared_preferences.dart';

/// The memory budget of the Rally restyle. Rally decodes its 13 scenery keys and item keys (both lights) and one light
/// of car sprites at a time, from the real manifests and files; the plan's ceiling is 40 MB (decimal, 40e6 bytes) at
/// the high-water mark: the most decoded at once across a day-to-night flip.
const _props = '../../assets/images/city/props';
const _propsFolder = 'packages/game_assets/images/city/props';
const _cars = '../../assets/images/rally/cars';
const _carsFolder = 'packages/game_assets/images/rally/cars';
const _items = '../../assets/images/rally/items';
const _itemsFolder = 'packages/game_assets/images/rally/items';

Future<ui.Image> _decodeFile(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

Future<String> _readText(String path) async => File(
  path.startsWith(_carsFolder)
      ? '$_cars/manifest.json'
      : path.startsWith(_itemsFolder)
      ? '$_items/manifest.json'
      : '$_props/manifest.json',
).readAsStringSync();

Future<ui.Image> _decode(String path) => _decodeFile(
  path.startsWith(_carsFolder)
      ? '$_cars/${path.substring('$_carsFolder/'.length)}'
      : path.startsWith(_itemsFolder)
      ? '$_items/${path.substring('$_itemsFolder/'.length)}'
      : '$_props/${path.substring('$_propsFolder/'.length)}',
);

void main() {
  test(
    'Rally decodes its 13 scenery keys, every car key and every item key, day and night, from the real manifests',
    () async {
      expect(rallySceneryKeys, hasLength(13));
      final art = await loadRallyArt(readText: _readText, decode: _decode);
      addTearDown(art.dispose);
      for (final daylight in [true, false]) {
        for (final key in rallySceneryKeys) {
          expect(art.scenery.spriteFor(key, daylight: daylight), isNotNull, reason: '$key daylight=$daylight');
        }
        expect(
          art.scenery.spriteFor('post', daylight: daylight),
          isNull,
          reason: 'a City prop Rally never draws is not decoded',
        );
      }
      expect(art.cars, isNull, reason: 'the cars decode one light at a time, not with the load');
      final carManifest = File('$_cars/manifest.json').readAsStringSync();
      final cars = await RallySpriteSet.fromManifest(carManifest, (file) => _decode('$_carsFolder/$file'));
      addTearDown(cars.dispose);
      expect(cars.tilePx, 512);
      expect(cars.headings, 32, reason: 'the real art has 32 baked headings');
      final manifest = jsonDecode(carManifest) as Map<String, Object?>;
      final sets = manifest['sets']! as Map<String, Object?>;
      for (final set in ['day', 'night']) {
        final keys = (sets[set]! as Map<String, Object?>).keys;
        expect(keys, isNotEmpty);
        for (final key in keys) {
          expect(cars.spriteFor(key, daylight: set == 'day'), isNotNull, reason: '$key $set');
        }
      }
      final items = art.items!;
      expect(items.tilePx, 256);
      final itemManifest = jsonDecode(File('$_items/manifest.json').readAsStringSync()) as Map<String, Object?>;
      final itemSets = itemManifest['sets']! as Map<String, Object?>;
      for (final set in ['day', 'night']) {
        final keys = (itemSets[set]! as Map<String, Object?>).keys.toSet();
        expect(keys, {
          'bolt',
          'shield',
          'cone',
          'rabbit',
          'shadow_bolt',
          'shadow_shield',
          'shadow_cone',
          'shadow_rabbit',
        }, reason: set);
        for (final key in keys) {
          expect(items.spriteFor(key, daylight: set == 'day'), isNotNull, reason: '$key $set');
        }
      }
    },
  );

  test('one light of cars decodes alone, and its time is printed', () async {
    final manifest = File('$_cars/manifest.json').readAsStringSync();
    for (final daylight in [true, false]) {
      final watch = Stopwatch()..start();
      final set = await RallySpriteSet.fromManifest(
        manifest,
        (file) => _decode('$_carsFolder/$file'),
        daylight: daylight,
      );
      watch.stop();
      addTearDown(set.dispose);
      // ignore: avoid_print
      print(
        'Rally one light of cars (${daylight ? 'day' : 'night'}): ${watch.elapsedMilliseconds} ms, '
        '${(set.decodedBytes / 1000000).toStringAsFixed(2)} MB',
      );
      expect(set.decodedBytes, greaterThan(0));
      expect(set.spriteFor('shadow_h00', daylight: daylight), isNotNull);
      expect(set.spriteFor('shadow_h00', daylight: !daylight), isNull, reason: 'the other light is not decoded');
    }
  });

  group('high-water mark', () {
    const size = Size(960, 540);

    Widget hostView() {
      final host = MemoryGameHost();
      for (final id in ['a', 'b']) {
        host.setPlayer(GamePlayer(id: id, number: id == 'a' ? 1 : 2, nickname: 'P$id'));
      }
      return RallyHostView(
        host: host,
        slots: const [RallySlot('a', SlotKind.phone), RallySlot('b', SlotKind.phone)],
        playerIds: const ['a', 'b'],
        laps: 3,
        help: SteeringHelp.light,
      );
    }

    testWidgets(
      'Rally decoded bytes across a day-to-night flip peak at one light of cars plus the rest, at most 40e6',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // Every decode is counted; after each one the bytes of the images not yet freed are the "now", the largest is
        // the peak. (A free only lowers the count, so the peak is always seen right after a decode.)
        final live = <({ui.Image image, bool cars, bool day})>[];
        var peak = 0;
        var peakAt = '';
        Future<ui.Image> counting(String path) async {
          final image = await _decode(path);
          live.add((image: image, cars: path.startsWith(_carsFolder), day: path.contains('/day/')));
          final now = live
              .where((e) => !e.image.debugDisposed)
              .fold(0, (s, e) => s + e.image.width * e.image.height * 4);
          if (now > peak) {
            peak = now;
            peakAt = path;
          }
          return image;
        }

        SharedPreferences.setMockInitialValues({});
        final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
        final container = ProviderContainer(
          overrides: [
            prefsProvider.overrideWithValue(prefs),
            rallyArtLoaderProvider.overrideWithValue(() => loadRallyArt(readText: _readText, decode: counting)),
          ],
        );
        addTearDown(container.dispose);
        container.listen(rallyArtProvider, (_, _) {});

        Widget app({required bool day, required Key boardKey}) => UncontrolledProviderScope(
          container: container,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: size),
              child: ToyLookScope(
                look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
                child: ToyBoardTime(
                  time: day ? ToyTime.day : ToyTime.night,
                  child: SizedBox.fromSize(
                    size: size,
                    child: RallyArtScopeRoot(
                      child: KeyedSubtree(key: boardKey, child: hostView()),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        RallyArt? painted() => tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((c) => c.painter)
            .whereType<RallyBoardPainter>()
            .firstOrNull
            ?.art;

        Future<void> until(bool Function() done, String what) async {
          // The decodes are started inside the test's fake-async zone, so each waits for a pump to hand over the next.
          for (var i = 0; i < 4000 && !done(); i++) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
            await tester.pump();
          }
          expect(done(), isTrue, reason: '$what (decoded ${live.length}, art ${painted()}, cars ${painted()?.cars})');
        }

        // The switch turns on: the scenery and items decode (both lights); the coming light (day) decodes ahead.
        container.read(lookSettingsProvider.notifier).setNewLook(true);
        await tester.pumpWidget(app(day: true, boardKey: const ValueKey('day board')));
        await until(() => painted()?.cars != null, 'the day board draws sprite cars');
        final art = (await tester.runAsync(() => container.read(rallyArtProvider.future)))!;
        final rest = art.scenery.decodedBytes + art.items!.decodedBytes;
        final dayCars = live.where((e) => e.cars && e.day).fold(0, (s, e) => s + e.image.width * e.image.height * 4);
        expect(live.where((e) => e.cars && !e.day), isEmpty, reason: 'night cars have not decoded');

        // The coming game is at night while the day board is mounted: night waits, the day board keeps its cars.
        await tester.pumpWidget(app(day: false, boardKey: const ValueKey('day board')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
        expect(painted()!.cars, isNotNull, reason: 'the day board keeps its cars');
        expect(live.where((e) => e.cars && !e.day), isEmpty, reason: 'night waits for the day board');

        // The rematch: the night board mounts in the frame the day board unmounts.
        await tester.pumpWidget(app(day: false, boardKey: const ValueKey('night board')));
        await until(
          () => painted()?.cars != null && live.any((e) => e.cars && !e.day),
          'the night board draws its cars',
        );
        await tester.pump();
        expect(
          live.where((e) => e.cars && e.day).every((e) => e.image.debugDisposed),
          isTrue,
          reason: 'the day cars are freed',
        );
        final nightCars = live.where((e) => e.cars && !e.day).fold(0, (s, e) => s + e.image.width * e.image.height * 4);

        const slack =
            100000; // the counts are exact (w x h x 4 per image); 0.1 MB keeps a one-entry manifest tweak from flaking
        final oneLight = dayCars > nightCars ? dayCars : nightCars;
        // ignore: avoid_print
        print(
          'Rally decoded MB high-water: peak ${(peak / 1000000).toStringAsFixed(2)} (at $peakAt), '
          'day cars ${(dayCars / 1000000).toStringAsFixed(2)}, night cars ${(nightCars / 1000000).toStringAsFixed(2)}, '
          'scenery + items ${(rest / 1000000).toStringAsFixed(2)}',
        );
        expect(peak, lessThanOrEqualTo(40e6));
        expect(peak, lessThanOrEqualTo(oneLight + rest + slack), reason: 'never both lights of cars at once');

        // Switch off: everything is freed after the next frame.
        container.read(lookSettingsProvider.notifier).setNewLook(false);
        for (var i = 0; i < 4; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump(const Duration(milliseconds: 1));
        }
        expect(painted(), isNull, reason: 'off: the board is today\'s');
        expect(live.map((e) => e.image.debugDisposed), everyElement(isTrue));
      },
      timeout: const Timeout(Duration(seconds: 100)),
    );
  });
}
