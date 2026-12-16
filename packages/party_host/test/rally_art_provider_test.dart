import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:rally_game/rally_game.dart' hide rallySceneryKeys;
import 'package:shared_preferences/shared_preferences.dart';

/// The Rally art provider (New look switch): null off, loaded on, an error value on a failed load, freed one frame
/// after the switch goes off, and never sharing an image with the City props. The images are tiny ones made in code.

const _manifestPath = '../../assets/images/city/props/manifest.json';
const _carsManifestPath = '../../assets/images/rally/cars/manifest.json';

const _itemsManifestPath = '../../assets/images/rally/items/manifest.json';

int _keysPerSet(String manifestPath) =>
    (((jsonDecode(File(manifestPath).readAsStringSync()) as Map<String, Object?>)['sets']!
                as Map<String, Object?>)['day']!
            as Map<String, Object?>)
        .length;

/// The images one load decodes: 13 scenery keys and every item key, a day image and a night image each. The car sprites
/// decode later, one light at a time.
final _imageCount = 26 + 2 * _keysPerSet(_itemsManifestPath);

/// The car images of one light.
final _carsOneLight = _keysPerSet(_carsManifestPath);
const _size = Size(960, 540);
const _boundary = Key('rally-art-provider-boundary');

/// The keys Rally draws, written out (13 keys, day and night).
const _keys = {
  'lamp',
  'pine_light',
  'pine_dark',
  'ball_light',
  'ball_dark',
  'bush_light',
  'bush_dark',
  'flower_pink',
  'flower_yellow',
  'flower_white',
  'flower_lavender',
  'hen',
  'fox',
};

Future<ui.Image> _tinyImage() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 4, 4), Paint());
  final picture = recorder.endRecording();
  final image = await picture.toImage(4, 4);
  picture.dispose();
  return image;
}

/// The art from the real City props manifest, limited to Rally's keys, with every decoded image added to [images].
Future<RallyArt> _art(List<ui.Image> images) => loadRallyArt(
  readText: (path) async => File(
    path.contains('/rally/cars/')
        ? _carsManifestPath
        : path.contains('/rally/items/')
        ? _itemsManifestPath
        : _manifestPath,
  ).readAsStringSync(),
  decode: (_) async {
    final image = await _tinyImage();
    images.add(image);
    return image;
  },
);

Future<ProviderContainer> _container({
  required Future<RallyArt> Function() loader,
  List<Override> more = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [prefsProvider.overrideWithValue(prefs), rallyArtLoaderProvider.overrideWithValue(loader), ...more],
  );
  addTearDown(container.dispose);
  container.listen(rallyArtProvider, (_, _) {});
  return container;
}

void _setSwitch(ProviderContainer container, {required bool on}) =>
    container.read(lookSettingsProvider.notifier).setNewLook(on);

void main() {
  test('the Rally keys are the 13 the plan names', () {
    expect(rallySceneryKeys, _keys);
  });

  test('the default loader decodes only Rally keys, both sets, from the City props manifest', () async {
    final images = <ui.Image>[];
    final art = await _art(images);
    expect(images, hasLength(_imageCount), reason: '13 keys and every item key, day and night; no car yet');
    expect(art.cars, isNull);
    expect(art.carLights, isNotNull);
    expect(art.items, isNotNull);
    for (final key in _keys) {
      expect(art.scenery.spriteFor(key, daylight: true), isNotNull, reason: '$key by day');
      expect(art.scenery.spriteFor(key, daylight: false), isNotNull, reason: '$key by night');
    }
    expect(art.scenery.spriteFor('post', daylight: true), isNull, reason: 'a City prop Rally never draws');
    expect(art.scenery.tilePx, 384);
    art.dispose();
  });

  test('null while the switch is off', () async {
    final container = await _container(loader: () => _art([]));
    expect(await container.read(rallyArtProvider.future), isNull);
  });

  test('a value once the switch is on, held while it stays on', () async {
    final images = <ui.Image>[];
    final container = await _container(loader: () => _art(images));
    _setSwitch(container, on: true);
    final art = await container.read(rallyArtProvider.future);
    expect(art, isNotNull);
    expect(images, hasLength(_imageCount));
    await Future<void>.delayed(Duration.zero);
    expect(images.map((image) => image.debugDisposed), everyElement(isFalse), reason: 'held while on');
  });

  test('a failed load is an error value and is not retried', () async {
    var calls = 0;
    final container = await _container(
      loader: () async {
        calls++;
        throw StateError('no art');
      },
    );
    _setSwitch(container, on: true);
    await expectLater(container.read(rallyArtProvider.future), throwsStateError);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(container.read(rallyArtProvider).hasError, isTrue);
    expect(container.read(rallyArtProvider).value, isNull);
    expect(calls, 1, reason: 'retry is off');
  });

  testWidgets('switch off after the art loads: every image is freed after the next frame', (tester) async {
    final images = <ui.Image>[];
    final container = (await tester.runAsync(() => _container(loader: () => _art(images))))!;
    await tester.runAsync(() async {
      _setSwitch(container, on: true);
      await container.read(rallyArtProvider.future);
      _setSwitch(container, on: false);
      expect(await container.read(rallyArtProvider.future), isNull);
    });
    expect(images, hasLength(_imageCount));
    expect(images.map((image) => image.debugDisposed), everyElement(isFalse), reason: 'held until the next frame');
    await tester.pump();
    expect(images.map((image) => image.debugDisposed), everyElement(isTrue), reason: 'freed on switch off');
  });

  testWidgets('switch off frees a decoded light of cars too, after the next frame, and only one light was decoded', (
    tester,
  ) async {
    final images = <ui.Image>[];
    final container = (await tester.runAsync(() => _container(loader: () => _art(images))))!;
    final held = await tester.runAsync(() async {
      _setSwitch(container, on: true);
      final art = (await container.read(rallyArtProvider.future))!;
      final handle = art.carLights!.acquire(true);
      while (handle.sprites == null) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      return handle;
    });
    expect(held!.sprites, isNotNull);
    expect(images, hasLength(_imageCount + _carsOneLight), reason: 'one light of cars, not both');
    await tester.runAsync(() async {
      _setSwitch(container, on: false);
      expect(await container.read(rallyArtProvider.future), isNull);
    });
    expect(images.map((image) => image.debugDisposed), contains(isFalse), reason: 'held until the next frame');
    await tester.pump();
    expect(images.map((image) => image.debugDisposed), everyElement(isTrue), reason: 'everything freed, cars included');
    expect(held.sprites, isNull);
  });

  test('switch off while loading: the art that arrives is freed on arrival', () async {
    final gate = Completer<RallyArt>();
    final images = <ui.Image>[];
    final container = await _container(loader: () => gate.future);
    _setSwitch(container, on: true);
    final pending = container.read(rallyArtProvider.future);
    _setSwitch(container, on: false);
    await Future<void>.delayed(Duration.zero);

    gate.complete(await _art(images));
    expect(await pending, isNull);
    expect(images, hasLength(_imageCount));
    expect(images.map((image) => image.debugDisposed), everyElement(isTrue), reason: 'disposed on arrival');
  });

  testWidgets('Rally art freed while City props are alive: the City images stay, and still paint', (tester) async {
    final cityImages = <ui.Image>[];
    final rallyImages = <ui.Image>[];
    Future<CityPropSprites> cityLoader() async {
      final day = await _tinyImage();
      final night = await _tinyImage();
      cityImages
        ..add(day)
        ..add(night);
      return CityPropSprites.fromManifest(
        File(_manifestPath).readAsStringSync(),
        (file) async => file.startsWith('day/') ? day : night,
      );
    }

    final container = (await tester.runAsync(
      () => _container(
        loader: () => _art(rallyImages),
        more: [cityPropSpriteLoaderProvider.overrideWithValue(cityLoader)],
      ),
    ))!;
    final city = await tester.runAsync(() async {
      container.listen(cityPropSpritesProvider, (_, _) {});
      _setSwitch(container, on: true);
      await container.read(rallyArtProvider.future);
      return container.read(cityPropSpritesProvider.future);
    });
    expect(city, isNotNull);
    expect(cityImages, hasLength(2));
    expect(rallyImages, hasLength(_imageCount));
    expect(
      rallyImages.any(cityImages.contains),
      isFalse,
      reason: 'Rally decodes its own images; it shares none with the City provider',
    );

    // Rally's art alone is dropped (the City provider stays on).
    container.invalidate(rallyArtProvider);
    await tester.pump();
    expect(rallyImages.map((image) => image.debugDisposed), everyElement(isTrue), reason: 'Rally freed its own');
    expect(cityImages.map((image) => image.debugDisposed), everyElement(isFalse), reason: 'City images untouched');

    // A City image still paints: a disposed one would throw here.
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImage(cityImages.first, Offset.zero, Paint());
    recorder.endRecording().dispose();
    expect(tester.takeException(), isNull);
  });

  group('the Rally board under the scope', () {
    Widget app(
      ProviderContainer container, {
      required bool day,
      required bool phone,
      required bool scope,
      required Widget board,
    }) {
      final content = scope ? RallyArtScopeRoot(child: board) : board;
      return UncontrolledProviderScope(
        container: container,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: _size),
            child: ToyLookScope(
              look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
              child: ToyBoardTime(
                time: day ? ToyTime.day : ToyTime.night,
                child: RepaintBoundary(
                  key: _boundary,
                  child: SizedBox.fromSize(size: _size, child: content),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget hostView({required bool phone}) {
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
        playerId: phone ? 'a' : null,
        wholeMatch: !phone,
      );
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
    }

    Future<Uint8List> frame(WidgetTester tester) async {
      await settle(tester);
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundary));
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData();
        image.dispose();
        return data!.buffer.asUint8List();
      });
      return bytes!;
    }

    RallyBoardPainter? painter(WidgetTester tester) => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<RallyBoardPainter>()
        .firstOrNull;

    Future<void> switchTo(WidgetTester tester, ProviderContainer container, {required bool on}) async {
      _setSwitch(container, on: on);
      if (on) {
        await tester.runAsync(() => container.read(rallyArtProvider.future).then<void>((_) {}, onError: (_) {}));
      }
      await tester.pump();
      await settle(tester);
    }

    testWidgets('the clay look follows the switch once the art is loaded, and only then', (tester) async {
      tester.view.physicalSize = _size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = (await tester.runAsync(() => _container(loader: () => _art([]))))!;
      await tester.pumpWidget(app(container, day: true, phone: false, scope: true, board: hostView(phone: false)));
      expect(painter(tester)!.clay, isFalse, reason: 'switch off: today\'s board');
      await switchTo(tester, container, on: true);
      expect(painter(tester)!.clay, isTrue, reason: 'switch on and the art loaded: clay');
      await switchTo(tester, container, on: false);
      expect(painter(tester)!.clay, isFalse, reason: 'switch off again');
    });

    for (final day in [true, false]) {
      for (final phone in [false, true]) {
        final name = '${day ? 'day' : 'night'}, ${phone ? 'phone follow camera' : 'TV whole board'}';

        testWidgets('$name: on hands the board the art; on then off is the no-scope frame', (tester) async {
          tester.view.physicalSize = _size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final images = <ui.Image>[];
          final container = (await tester.runAsync(() => _container(loader: () => _art(images))))!;

          await tester.pumpWidget(
            app(
              container,
              day: day,
              phone: phone,
              scope: false,
              board: hostView(phone: phone),
            ),
          );
          final today = await frame(tester);

          await tester.pumpWidget(
            app(
              container,
              day: day,
              phone: phone,
              scope: true,
              board: hostView(phone: phone),
            ),
          );
          expect(painter(tester)!.art, isNull, reason: 'off: no art');
          expect(await frame(tester), orderedEquals(today), reason: 'a scope that holds none changes no pixel');

          await switchTo(tester, container, on: true);
          expect(painter(tester)!.art, isNotNull, reason: 'on: the board is handed the art');
          expect(images, hasLength(_imageCount + _carsOneLight), reason: 'and one light of cars, the board\'s');
          expect(painter(tester)!.art!.cars, isNotNull, reason: 'the board draws its light\'s sprite cars');

          await switchTo(tester, container, on: false);
          expect(tester.takeException(), isNull);
          expect(painter(tester)!.art, isNull, reason: 'off again: no art');
          expect(images.map((image) => image.debugDisposed), everyElement(isTrue), reason: 'freed after the frame');
          expect(await frame(tester), orderedEquals(today), reason: 'on then off is the never-on frame');
        });

        testWidgets('$name: a failed load draws today\'s art', (tester) async {
          tester.view.physicalSize = _size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final container = (await tester.runAsync(() => _container(loader: () async => throw StateError('no art'))))!;

          await tester.pumpWidget(
            app(
              container,
              day: day,
              phone: phone,
              scope: false,
              board: hostView(phone: phone),
            ),
          );
          final today = await frame(tester);

          await tester.pumpWidget(
            app(
              container,
              day: day,
              phone: phone,
              scope: true,
              board: hostView(phone: phone),
            ),
          );
          await switchTo(tester, container, on: true);
          expect(container.read(rallyArtProvider).hasError, isTrue);
          expect(painter(tester)!.art, isNull, reason: 'an error value hands the board no art');
          expect(await frame(tester), orderedEquals(today));
        });
      }
    }
  });
}
