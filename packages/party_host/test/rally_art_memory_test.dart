import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show loadRallyArt, rallySceneryKeys;

/// A.4 of the Rally restyle: the memory budget. Rally decodes only its 13 scenery keys, day and night, from the real
/// City props manifest and files; the plan's ceiling for them is 40 MB (decimal, 40e6 bytes).
const _props = '../../assets/images/city/props';
const _folder = 'packages/game_assets/images/city/props';

Future<ui.Image> _decodeFile(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

void main() {
  test('Rally decodes exactly its 13 scenery keys, day and night, from the real props manifest', () async {
    expect(rallySceneryKeys, hasLength(13));
    final art = await loadRallyArt(
      readText: (path) async => File('$_props/manifest.json').readAsStringSync(),
      decode: (path) => _decodeFile('$_props/${path.substring('$_folder/'.length)}'),
    );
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
    expect(art.cars, isNull);
    expect(art.items, isNull);
  });

  test('Rally decoded bytes (13 scenery keys, day and night) are at most 40e6', () async {
    final art = await loadRallyArt(
      readText: (path) async => File('$_props/manifest.json').readAsStringSync(),
      decode: (path) => _decodeFile('$_props/${path.substring('$_folder/'.length)}'),
    );
    addTearDown(art.dispose);
    // ignore: avoid_print
    print('Rally decoded MB: ${(art.decodedBytes / 1000000).toStringAsFixed(2)}');
    expect(art.decodedBytes, greaterThan(0));
    expect(art.decodedBytes, lessThanOrEqualTo(40e6));
  });
}
