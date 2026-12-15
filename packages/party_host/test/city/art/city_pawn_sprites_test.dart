import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_pawn_sprites.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Toy Pawn layers (batch 4A): the manifest, the load, the switch-off path and the memory bar.

const _assets = '../../assets/images/city';
const _manifestPath = '$_assets/pawns/manifest.json';

const _colors = ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow'];
const _faces = ['smile', 'blink', 'happy', 'oops'];

/// The keys the art spec lists (written out here, not read from the manifest under test).
final _dayKeys = <String>{
  'shadow',
  for (final c in _colors) 'body_$c',
  for (final f in _faces) 'face_$f',
  for (final c in _colors) 'acc_ears_$c',
  'acc_antenna',
  'acc_bow',
  'acc_cap',
  'acc_tuft',
  'acc_crown',
};
final _nightKeys = <String>{..._dayKeys, 'lantern'};

Future<ui.Image> _image(int w, int h) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint());
  final picture = recorder.endRecording();
  final image = await picture.toImage(w, h);
  picture.dispose();
  return image;
}

Future<ui.Image> _decodeFile(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

Future<ProviderContainer> _container(Future<CityPawnSprites> Function() loader) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [prefsProvider.overrideWithValue(prefs), cityPawnSpriteLoaderProvider.overrideWithValue(loader)],
  );
  addTearDown(container.dispose);
  container.listen(cityPawnSpritesProvider, (_, _) {});
  return container;
}

void main() {
  final manifest = File(_manifestPath).readAsStringSync();

  Future<CityPawnSprites> recorded(List<ui.Image> images) => CityPawnSprites.fromManifest(manifest, (file) async {
    final image = await _image(4, 4);
    images.add(image);
    return image;
  });

  group('manifest', () {
    test('every key in the manifest decodes once, day 22 and night 23', () async {
      final calls = <String>[];
      final sprites = await CityPawnSprites.fromManifest(manifest, (file) async {
        calls.add(file);
        return _image(4, 4);
      });
      addTearDown(sprites.dispose);
      expect(calls, hasLength(45));
      expect(calls.toSet(), hasLength(45), reason: 'no file decoded twice');
      expect(calls.where((f) => f.startsWith('day/')), hasLength(22));
      expect(calls.where((f) => f.startsWith('night/')), hasLength(23));
      for (final key in _dayKeys) {
        expect(sprites.spriteFor(key, daylight: true), isNotNull, reason: 'day $key');
      }
      for (final key in _nightKeys) {
        expect(sprites.spriteFor(key, daylight: false), isNotNull, reason: 'night $key');
      }
      expect(sprites.spriteFor('lantern', daylight: true), isNull, reason: 'the lantern is night only');
      expect(sprites.spriteFor('no_such_layer', daylight: true), isNull);
    });

    test('the shared canvas, tile and anchor come from the manifest', () async {
      final sprites = await recorded([]);
      addTearDown(sprites.dispose);
      expect(sprites.tilePx, 256);
      expect(sprites.canvasPx, 384);
      expect(sprites.anchor, const Offset(192, 300));
      // The shadow's crop on the canvas (spec: x 66, y 229, 295 x 147).
      expect(sprites.spriteFor('shadow', daylight: true)!.rect, const Rect.fromLTWH(66, 229, 295, 147));
    });

    test('colors, accessories and faces keep the protocol order', () async {
      final sprites = await recorded([]);
      addTearDown(sprites.dispose);
      expect(sprites.colors, _colors);
      expect(sprites.accessories, ['ears', 'antenna', 'bow', 'cap', 'tuft', 'crown']);
      expect(sprites.faces, _faces);
    });

    test('a bad manifest throws, and what was decoded is freed', () async {
      final bad = <String, String>{
        'not json': 'nope {',
        'wrong version': manifest.replaceFirst('"version": 1', '"version": 2'),
        'no night set': '{"version":1,"tilePx":256,"canvasPx":384,"anchor":[192,300],"sets":{"day":{}}}',
        'entry without a file':
            '{"version":1,"tilePx":256,"canvasPx":384,"anchor":[192,300],'
            '"sets":{"day":{"shadow":{"x":1,"y":1,"w":1,"h":1}},"night":{}}}',
      };
      for (final entry in bad.entries) {
        final images = <ui.Image>[];
        await expectLater(
          CityPawnSprites.fromManifest(entry.value, (file) async {
            final image = await _image(4, 4);
            images.add(image);
            return image;
          }),
          throwsA(anything),
          reason: entry.key,
        );
        expect(images.map((i) => i.debugDisposed), everyElement(isTrue), reason: '${entry.key}: freed');
      }
    });

    test('a decode that fails mid-way frees the images already decoded', () async {
      final images = <ui.Image>[];
      var n = 0;
      await expectLater(
        CityPawnSprites.fromManifest(manifest, (file) async {
          if (++n == 30) throw StateError('broken file');
          final image = await _image(4, 4);
          images.add(image);
          return image;
        }),
        throwsStateError,
      );
      expect(images, hasLength(29));
      expect(images.map((i) => i.debugDisposed), everyElement(isTrue));
    });

    test('decodedBytes counts width x height x 4 over both sets', () async {
      final sprites = await CityPawnSprites.fromManifest(manifest, (file) => _image(10, 5));
      addTearDown(sprites.dispose);
      expect(sprites.decodedBytes, 45 * 10 * 5 * 4);
    });
  });

  group('switch', () {
    testWidgets('switch on loads and holds; switch off disposes every pawn image after the next frame', (tester) async {
      final images = <ui.Image>[];
      await tester.runAsync(() async {
        final container = await _container(() => recorded(images));
        expect(await container.read(cityPawnSpritesProvider.future), isNull, reason: 'off: nothing loaded');
        container.read(lookSettingsProvider.notifier).setNewLook(true);
        final sprites = (await container.read(cityPawnSpritesProvider.future))!;
        expect(sprites.spriteFor('body_blue', daylight: true), isNotNull);
        expect(images, hasLength(45));
        await Future<void>.delayed(Duration.zero);
        expect(images.map((i) => i.debugDisposed), everyElement(isFalse), reason: 'held while on');
        container.read(lookSettingsProvider.notifier).setNewLook(false);
        expect(await container.read(cityPawnSpritesProvider.future), isNull);
        expect(images.map((i) => i.debugDisposed), everyElement(isFalse), reason: 'held until the next frame');
      });
      await tester.pump();
      expect(images.map((i) => i.debugDisposed), everyElement(isTrue), reason: 'freed on switch off');
    });

    test('switch off while loading: the images that arrive are disposed', () async {
      final gate = Completer<CityPawnSprites>();
      final images = <ui.Image>[];
      final container = await _container(() => gate.future);
      container.read(lookSettingsProvider.notifier).setNewLook(true);
      final pending = container.read(cityPawnSpritesProvider.future);
      container.read(lookSettingsProvider.notifier).setNewLook(false);
      await Future<void>.delayed(Duration.zero);
      gate.complete(await recorded(images));
      expect(await pending, isNull);
      expect(images, hasLength(45));
      expect(images.map((i) => i.debugDisposed), everyElement(isTrue), reason: 'disposed on arrival');
    });

    test('a bad manifest leaves the pawns unloaded (the code pawn stays)', () async {
      final container = await _container(() => CityPawnSprites.fromManifest('{"version":9}', (file) => _image(4, 4)));
      container.read(lookSettingsProvider.notifier).setNewLook(true);
      await expectLater(container.read(cityPawnSpritesProvider.future), throwsA(anything));
      expect(container.read(cityPawnSpritesProvider).value, isNull);
      expect(container.read(cityPawnSpritesProvider).hasError, isTrue);
    });
  });

  test('houses + props + pawns decode to at most 40 MB (Fable C3)', () async {
    String read(String folder) => File('$_assets/$folder/manifest.json').readAsStringSync();
    final houses = await CityHouseSprites.fromManifest(read('houses'), (file) => _decodeFile('$_assets/houses/$file'));
    final props = await CityPropSprites.fromManifest(
      read('props'),
      (file) => _decodeFile('$_assets/props/$file'),
      skip: cityPropSkippedSprites,
    );
    final pawns = await CityPawnSprites.fromManifest(read('pawns'), (file) => _decodeFile('$_assets/pawns/$file'));
    addTearDown(pawns.dispose);
    addTearDown(props.dispose);
    addTearDown(houses.dispose);
    final total = pawns.decodedBytes + props.decodedBytes + houses.decodedBytes;
    // ignore: avoid_print
    print(
      'decodedBytes MB: pawns ${_mb(pawns.decodedBytes)} props ${_mb(props.decodedBytes)} '
      'houses ${_mb(houses.decodedBytes)} total ${_mb(total)}',
    );
    expect(pawns.decodedBytes, inInclusiveRange(2200000, 2500000), reason: 'art spec: 2.29 MB decoded');
    expect(total, lessThanOrEqualTo(40 * 1000 * 1000));
  });
}

String _mb(int bytes) => (bytes / 1000000).toStringAsFixed(2);
