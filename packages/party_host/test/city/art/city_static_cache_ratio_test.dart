import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/ui/host_frame.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

const _small = Size(400, 300);
const _tablet = Size(960, 540);
const _tallFrame = Size(960, 600);
const _tvScale = 2.0;
const _tabletScale = 1.333;
const _tabletDpr = 2.0;
const _capRatio = 3.0;

/// Draws one square, so a build has something to render.
void _draw(Canvas canvas) => canvas.drawRect(const Rect.fromLTWH(0, 0, 10, 10), Paint());

/// Builds [size] at [ratio] on [cache] and waits for the image; the build needs the real event loop.
Future<void> _build(WidgetTester tester, CityStaticCache cache, Size size, double ratio) async {
  await tester.runAsync(() => cache.build(size, _draw, pixelRatio: ratio));
}

void _expectSize(ui.Image? image, int width, int height, String reason) {
  expect(image, isNotNull, reason: reason);
  expect('${image!.width}x${image.height}', '${width}x$height', reason: reason);
}

/// What a test can change after the first pump: the frame scale, and the device ratio via the view key.
typedef _Setup = ({double scale, double dpr});

class _Screen extends StatelessWidget {
  const _Screen({required this.setup, required this.frame, required this.child});

  final ValueNotifier<_Setup> setup;
  final Size frame;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<_Setup>(
    valueListenable: setup,
    builder: (context, value, _) => Align(
      alignment: Alignment.topLeft,
      child: HostFrameInfo(
        scale: value.scale,
        frame: frame,
        child: SizedBox.fromSize(
          size: frame,
          child: KeyedSubtree(key: ValueKey(value.dpr), child: child),
        ),
      ),
    ),
  );
}

CityStaticCache _cacheOf(WidgetTester tester) {
  final view = tester.widget<CustomPaint>(
    find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)).first,
  );
  return (view.painter! as CityPainter).cache;
}

/// Mounts a map in [frame] at frame [scale] under a view of [dpr], and waits for its image.
Future<(ValueNotifier<_Setup>, CityStaticCache)> _mount(
  WidgetTester tester,
  Size frame,
  double scale,
  double dpr,
) async {
  final setup = ValueNotifier<_Setup>((scale: scale, dpr: 1.0));
  addTearDown(setup.dispose);
  await pumpHostLook(
    tester,
    HostLook.menu,
    screen: _Screen(
      setup: setup,
      frame: frame,
      child: CityMapView(
        snapshot: CitySnapshot(
          board: boardFor(4),
          rules: CityRules.standard,
          tilesBuilt: const {},
          tokens: const [],
          bolts: null,
          hasRoadworks: false,
        ),
      ),
    ),
    size: frame,
  );
  tester.view.devicePixelRatio = dpr;
  tester.view.physicalSize = frame * (scale * dpr);
  addTearDown(tester.view.reset);
  setup.value = (scale: scale, dpr: dpr);
  await tester.pump();
  await _untilImage(tester, frame, scale * dpr);
  return (setup, _cacheOf(tester));
}

Future<void> _untilImage(WidgetTester tester, Size frame, double ratio) async {
  final cache = _cacheOf(tester);
  if (cache.imageFor(frame, pixelRatio: ratio) != null) return;
  final done = Completer<void>();
  void onBuilt() {
    if (cache.imageFor(frame, pixelRatio: ratio) != null && !done.isCompleted) done.complete();
  }

  cache.addListener(onBuilt);
  try {
    await tester.runAsync(
      () => done.future.timeout(untilBuiltTimeout, onTimeout: () => throw TestFailure('no image at $ratio')),
    );
  } finally {
    cache.removeListener(onBuilt);
  }
}

void main() {
  group('CityStaticCache builds at the pixel ratio', () {
    testWidgets('a 400x300 map at ratio 2 is 800x600 and at 1.5 is 600x450', (tester) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);

      await _build(tester, cache, _small, 2.0);
      _expectSize(cache.imageFor(_small, pixelRatio: 2.0), 800, 600, 'ratio 2');

      await _build(tester, cache, _small, 1.5);
      _expectSize(cache.imageFor(_small, pixelRatio: 1.5), 600, 450, 'ratio 1.5');
    });

    testWidgets('the long side is capped at cityMaxImageSidePx: 1920x1080 at ratio 3 is 4096x2304', (tester) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);

      await _build(tester, cache, tvSize, _capRatio);

      _expectSize(cache.imageFor(tvSize, pixelRatio: _capRatio), 4096, 2304, 'capped');
      expect(CityStaticCache.effectiveRatio(tvSize, _capRatio), cityMaxImageSidePx / tvSize.width);
    });

    testWidgets('an image is found only for the size and effective ratio it was built for', (tester) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);

      await _build(tester, cache, _small, 2.0);

      expect(cache.imageFor(_small, pixelRatio: 2.0), isNotNull);
      expect(cache.imageFor(_small), isNull, reason: 'ratio 1 is another ratio');
      expect(cache.imageFor(const Size(400, 301), pixelRatio: 2.0), isNull, reason: 'another size');

      cache.request(_small, _draw, pixelRatio: 2.0);
      expect(cache.buildCount, 1, reason: 'the same ratio is not built again');

      await tester.runAsync(() => cache.build(_small, _draw));
      expect(cache.buildCount, 2, reason: 'another ratio builds once more');
      expect(cache.imageFor(_small), isNotNull);
      expect(cache.imageFor(_small, pixelRatio: 2.0), isNull);
    });

    testWidgets('two ratios the cap lowers to the same value share one build', (tester) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);

      await _build(tester, cache, tvSize, _capRatio);
      cache.request(tvSize, _draw, pixelRatio: _capRatio + 1);

      expect(cache.buildCount, 1);
      expect(cache.imageFor(tvSize, pixelRatio: _capRatio + 1), isNotNull);
    });
  });

  group('CityMapView builds at frame scale x device ratio', () {
    testWidgets('a TV frame at scale 2 under device ratio 1 gets a 1920x1080 image', (tester) async {
      final (_, cache) = await _mount(tester, _tablet, _tvScale, 1.0);

      _expectSize(cache.imageFor(_tablet, pixelRatio: _tvScale), 1920, 1080, 'TV');
    });

    testWidgets('a 960x600 frame at scale 1.333 under device ratio 2 gets a 2560x1600 image', (tester) async {
      final (_, cache) = await _mount(tester, _tallFrame, _tabletScale, _tabletDpr);

      _expectSize(cache.imageFor(_tallFrame, pixelRatio: _tabletScale * _tabletDpr), 2560, 1600, 'tablet');
    });

    testWidgets('with no frame info and device ratio 1 the image is the frame size', (tester) async {
      await pumpHostLook(
        tester,
        HostLook.menu,
        screen: Align(
          alignment: Alignment.topLeft,
          child: SizedBox.fromSize(
            size: _tablet,
            child: CityMapView(
              snapshot: CitySnapshot(
                board: boardFor(4),
                rules: CityRules.standard,
                tilesBuilt: const {},
                tokens: const [],
                bolts: null,
                hasRoadworks: false,
              ),
            ),
          ),
        ),
      );
      await _untilImage(tester, _tablet, 1.0);

      _expectSize(_cacheOf(tester).imageFor(_tablet), 960, 540, 'plain');
    });

    testWidgets('changing the frame scale builds the image again', (tester) async {
      final (setup, cache) = await _mount(tester, _tablet, 1.0, 1.0);
      expect(cache.buildCount, 1);

      setup.value = (scale: _tvScale, dpr: 1.0);
      await tester.pump();
      await _untilImage(tester, _tablet, _tvScale);

      expect(cache.buildCount, 2);
      _expectSize(cache.imageFor(_tablet, pixelRatio: _tvScale), 1920, 1080, 'new scale');
    });
  });
}
