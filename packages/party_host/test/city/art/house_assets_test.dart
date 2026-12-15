import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_assets/asset_manifest.dart';

/// The house art folder in the game_assets package, read from party_host's test directory.
const _houses = '../../assets/images/city/houses';

/// The two sets of house sprites, and the four kinds of house in each, four variants each.
const _sets = ['day', 'night'];
const _kinds = ['cog', 'candy', 'pepper', 'lantern'];

/// Where every house's picture sits in the 640 px canvas: anchor plus offset.
const _anchorSum = (320, 468);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('one day and one night sprite load through their asset keys and decode', () async {
    for (final set in _sets) {
      final data = await rootBundle.load('packages/$assetPackage/images/city/houses/$set/cog_0.webp');
      expect(data.lengthInBytes, greaterThan(0), reason: '$set/cog_0 has bytes');

      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(0), reason: '$set/cog_0 decodes');
      expect(frame.image.height, greaterThan(0), reason: '$set/cog_0 decodes');
    }
  });

  test('the manifest is version 2, with 16 houses in each set, each file on disk', () {
    final manifest = jsonDecode(File('$_houses/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    expect(manifest['version'], 2);

    final sets = manifest['sets'] as Map<String, dynamic>;
    expect(sets.keys, unorderedEquals(_sets));
    final expectedKeys = [
      for (final kind in _kinds)
        for (var i = 0; i < 4; i++) '${kind}_$i',
    ];
    expect(expectedKeys, hasLength(16));

    for (final set in _sets) {
      final entries = sets[set] as Map<String, dynamic>;
      expect(entries.keys, unorderedEquals(expectedKeys), reason: '$set keys');
      for (final key in expectedKeys) {
        final entry = entries[key] as Map<String, dynamic>;
        final file = entry['file'] as String;
        expect(file, '$set/$key.webp', reason: '$set/$key file name');
        expect(File('$_houses/$file').existsSync(), isTrue, reason: '$_houses/$file is on disk');

        final anchorX = entry['anchorX'] as int;
        final anchorY = entry['anchorY'] as int;
        final offsetX = entry['offsetX'] as int;
        final offsetY = entry['offsetY'] as int;
        expect(anchorX + offsetX, _anchorSum.$1, reason: '$set/$key x: anchor + offset');
        expect(anchorY + offsetY, _anchorSum.$2, reason: '$set/$key y: anchor + offset');
      }
    }
  });
}
