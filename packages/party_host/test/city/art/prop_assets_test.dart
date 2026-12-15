import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';

/// The prop art folder in the game_assets package, read from party_host's test directory.
const _props = '../../assets/images/city/props';

/// The two sets of prop sprites. The moon is night only.
const _daySprites = [
  'lamp',
  'post',
  'pine_light',
  'pine_dark',
  'ball_light',
  'ball_dark',
  'bush_dark',
  'bush_light',
  'hedge',
  'tuft',
  'reeds_a',
  'reeds_b',
  'reeds_c',
  'bed',
  'flower_white',
  'flower_yellow',
  'flower_pink',
  'flower_lavender',
  'hen',
  'fox',
  'fountain',
  'plaza_slab',
  'pond',
  'cloud',
];
const _nightOnlySprites = ['moon'];

/// Where every prop's picture sits in the 1280 px canvas: anchor plus offset.
const _anchorSum = (640, 800);

/// The number of placements in the manifest.
const _placementCount = 105;

/// The Center Plaza's first and last tile index on each axis (a 3x3 block of tiles).
const _plazaFirst = 5;
const _plazaLast = 7;

void main() {
  test('the manifest is version 2, with 24 day and 25 night sprites, each file on disk', () {
    final manifest = jsonDecode(File('$_props/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    expect(manifest['version'], 2);

    final sets = manifest['sets'] as Map<String, dynamic>;
    expect(sets.keys, unorderedEquals(['day', 'night']));

    final daySet = sets['day'] as Map<String, dynamic>;
    final nightSet = sets['night'] as Map<String, dynamic>;
    expect(daySet.keys, unorderedEquals(_daySprites), reason: 'day keys');
    expect(nightSet.keys, unorderedEquals([..._daySprites, ..._nightOnlySprites]), reason: 'night keys');
    expect(daySet, hasLength(24));
    expect(nightSet, hasLength(25));

    for (final set in ['day', 'night']) {
      final entries = sets[set] as Map<String, dynamic>;
      for (final key in entries.keys) {
        final entry = entries[key] as Map<String, dynamic>;
        final file = entry['file'] as String;
        expect(file, '$set/$key.webp', reason: '$set/$key file name');
        expect(File('$_props/$file').existsSync(), isTrue, reason: '$_props/$file is on disk');

        final anchorX = entry['anchorX'] as int;
        final anchorY = entry['anchorY'] as int;
        final offsetX = entry['offsetX'] as int;
        final offsetY = entry['offsetY'] as int;
        expect(anchorX + offsetX, _anchorSum.$1, reason: '$set/$key x: anchor + offset');
        expect(anchorY + offsetY, _anchorSum.$2, reason: '$set/$key y: anchor + offset');
      }
    }
  });

  test('there are 105 placements, and each sprite a placement names is in its set', () {
    final manifest = jsonDecode(File('$_props/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    final sets = manifest['sets'] as Map<String, dynamic>;
    final daySet = sets['day'] as Map<String, dynamic>;
    final nightSet = sets['night'] as Map<String, dynamic>;
    final placements = (manifest['placements'] as List).cast<Map<String, dynamic>>();
    expect(placements, hasLength(_placementCount));

    for (final placement in placements) {
      final key = placement['key'] as String;
      final sprite = placement['sprite'] as String;
      if (placement['nightOnly'] == true) {
        expect(nightSet.containsKey(sprite), isTrue, reason: '$key: $sprite is in the night set');
      } else {
        expect(daySet.containsKey(sprite), isTrue, reason: '$key: $sprite is in the day set');
        expect(nightSet.containsKey(sprite), isTrue, reason: '$key: $sprite is in the night set');
      }
    }
  });

  test('no prop placement other than post stands on a road cell; every post is on a plaza tile', () {
    final manifest = jsonDecode(File('$_props/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    final placements = (manifest['placements'] as List).cast<Map<String, dynamic>>();

    final roadCells = <(int, int)>{
      for (final cells in cityRoadCells.values)
        for (final cell in cells) (cell.gx, cell.gy),
    };

    final checked = <String>[];
    final posts = <String>[];
    for (final placement in placements) {
      if (placement.containsKey('layer')) continue;
      final key = placement['key'] as String;
      final sprite = placement['sprite'] as String;
      final gx = (placement['gx'] as num).toDouble();
      final gy = (placement['gy'] as num).toDouble();
      final tile = (gx.floor(), gy.floor());
      checked.add(key);
      if (sprite == 'post') {
        posts.add(key);
        final onPlaza =
            tile.$1 >= _plazaFirst && tile.$1 <= _plazaLast && tile.$2 >= _plazaFirst && tile.$2 <= _plazaLast;
        expect(onPlaza, isTrue, reason: '$key at tile $tile is not on a plaza tile');
      } else {
        expect(roadCells.contains(tile), isFalse, reason: '$key at tile $tile is on a road cell');
      }
    }
    // Ground and sky placements are not props; every other placement is checked.
    expect(checked, isNotEmpty);
    expect(posts, isNotEmpty);
  });
}
