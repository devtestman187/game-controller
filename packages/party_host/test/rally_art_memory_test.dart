import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show loadRallyArt, rallySceneryKeys;

/// The memory budget of the Rally restyle. Rally decodes its 13 scenery keys and every car sprite, day and night, from
/// the real manifests and files; the plan's ceiling for them together is 40 MB (decimal, 40e6 bytes).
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
      final cars = art.cars!;
      expect(cars.tilePx, 256);
      final manifest = jsonDecode(File('$_cars/manifest.json').readAsStringSync()) as Map<String, Object?>;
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

  test('Rally decoded bytes (13 scenery keys and every car key, day and night) are at most 40e6', () async {
    final art = await loadRallyArt(readText: _readText, decode: _decode);
    addTearDown(art.dispose);
    // ignore: avoid_print
    print(
      'Rally decoded MB: total ${(art.decodedBytes / 1000000).toStringAsFixed(2)}, '
      'scenery ${(art.scenery.decodedBytes / 1000000).toStringAsFixed(2)}, '
      'cars ${(art.cars!.decodedBytes / 1000000).toStringAsFixed(2)}, '
      'items ${(art.items!.decodedBytes / 1000000).toStringAsFixed(2)}',
    );
    expect(art.cars!.decodedBytes, greaterThan(0));
    expect(art.items!.decodedBytes, greaterThan(0));
    expect(art.decodedBytes, lessThanOrEqualTo(40e6));
  });
}
