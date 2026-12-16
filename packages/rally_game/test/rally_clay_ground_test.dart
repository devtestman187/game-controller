import 'dart:ui' show Canvas, Image, Offset, Paint, PaintingStyle, Path, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final track = RallyTrack.loopA;
  // A phone in landscape: the whole board is on screen.
  final phone = RallyStage.fit(const Size(844, 390));
  final tablet = RallyStage.fit(const Size(1920, 1080));

  _Rec frame(RallyClayGround g, RallyStage stage, {bool daylight = true}) {
    final c = _Rec();
    g.paint(c, stage, track, daylight: daylight);
    return c;
  }

  test('the ground is built once per key, not once per frame', () {
    final g = RallyClayGround();
    addTearDown(g.dispose);
    frame(g, phone);
    final built = g.buildCount;
    expect(built, greaterThan(0));
    expect(g.liveCount, built);
    for (var i = 0; i < 5; i++) {
      frame(g, phone);
    }
    expect(g.buildCount, built);
  });

  test('each frame draws only images, one per on-screen tile, and nothing else', () {
    final g = RallyClayGround();
    addTearDown(g.dispose);
    final c = frame(g, phone);
    expect(c.images, isNotEmpty);
    expect(c.draws.length, c.images.length);
    expect(c.images.length, g.liveCount);
  });

  test('only tiles that touch the screen are built and drawn', () {
    final whole = RallyClayGround(devicePixelRatio: 3);
    addTearDown(whole.dispose);
    frame(whole, tablet);
    // The same board shifted so only its top left corner stays on the screen.
    final shifted = RallyStage.placed(const Size(300, 200), unit: tablet.unit, origin: const Offset(-300, -100));
    final part = RallyClayGround(devicePixelRatio: 3);
    addTearDown(part.dispose);
    final c = frame(part, shifted);
    expect(part.liveCount, lessThan(whole.liveCount));
    expect(c.images, isNotEmpty);
    const screen = Rect.fromLTWH(0, 0, 300, 200);
    for (final i in c.images) {
      expect(i.dst.overlaps(screen), isTrue, reason: '${i.dst} is off screen');
    }
    // Scrolling on builds the newly visible tiles and keeps the board's key.
    final before = part.buildCount;
    final moved = RallyStage.placed(const Size(300, 200), unit: tablet.unit, origin: const Offset(-900, -400));
    frame(part, moved);
    expect(part.buildCount, greaterThan(before));
  });

  test('tiles of one board line up: drawn at the stage origin they cover the board corners', () {
    final g = RallyClayGround();
    addTearDown(g.dispose);
    final c = frame(g, phone);
    var union = c.images.first.dst;
    for (final i in c.images) {
      union = union.expandToInclude(i.dst);
    }
    final top = phone.project(0, 0);
    final bottom = phone.project(14, 14);
    final left = phone.project(0, 14);
    final right = phone.project(14, 0);
    for (final p in [top, bottom, left, right]) {
      expect(union.inflate(0.01).contains(p), isTrue, reason: '$p not covered by $union');
    }
  });

  test('a new board unit, light or pixel ratio rebuilds and disposes the old tiles', () {
    final g = RallyClayGround();
    addTearDown(g.dispose);
    frame(g, tablet);
    var old = g.tileImages;
    expect(old, isNotEmpty);
    frame(g, phone);
    expect(old.every((i) => i.debugDisposed), isTrue, reason: 'unit changed');
    old = g.tileImages;
    frame(g, phone, daylight: false);
    expect(old.every((i) => i.debugDisposed), isTrue, reason: 'light changed');
    old = g.tileImages;
    g.devicePixelRatio = 2;
    frame(g, phone, daylight: false);
    expect(old.every((i) => i.debugDisposed), isTrue, reason: 'pixel ratio changed');
    expect(g.tileImages.every((i) => !i.debugDisposed), isTrue);
  });

  test('dispose frees every tile and the cache can be used again', () {
    final g = RallyClayGround();
    frame(g, phone);
    final images = g.tileImages;
    g.dispose();
    expect(images.every((i) => i.debugDisposed), isTrue);
    expect(g.liveCount, 0);
    frame(g, phone);
    expect(g.liveCount, greaterThan(0));
    g.dispose();
  });

  test('at 3x no ground tile or scenery picture is over 1024 px a side, and all together stay under 16 MB', () {
    final g = RallyClayGround(devicePixelRatio: 3);
    final scenery = RallyClayScenery(devicePixelRatio: 3);
    addTearDown(g.dispose);
    addTearDown(scenery.dispose);
    frame(g, phone);
    final images = <Image>[...g.tileImages];
    for (final key in [...rallyClayPlantKeys, ...rallyClayItemKeys]) {
      images.add(scenery.build(key, daylight: true, unit: phone.unit).image);
    }
    var bytes = 0;
    for (final i in images) {
      expect(i.width, lessThanOrEqualTo(1024));
      expect(i.height, lessThanOrEqualTo(1024));
      bytes += i.width * i.height * 4;
    }
    expect(bytes, lessThanOrEqualTo(16 * 1024 * 1024));
    // And the ground is more than one tile, so the split is real.
    expect(g.tileImages.length, greaterThan(1));
    for (final i in images.skip(g.tileImages.length)) {
      i.dispose();
    }
  });

  test('tiles stay within 1024 px a side at other pixel ratios too', () {
    for (final dpr in [1.0, 2.0, 2.625, 3.5]) {
      final g = RallyClayGround(devicePixelRatio: dpr);
      frame(g, tablet);
      for (final i in g.tileImages) {
        expect(i.width, lessThanOrEqualTo(1024), reason: 'dpr $dpr');
        expect(i.height, lessThanOrEqualTo(1024), reason: 'dpr $dpr');
      }
      g.dispose();
    }
  });

  group('inside paintRallyTrack', () {
    final cars = [
      RallyCarView(id: 'a', x: 3, y: 3, heading: 0.5, speed: 3, driftTier: 2, boostRemaining: 0, progress: 1, lap: 0),
    ];
    const skids = [RallySkid(3, 3, 0.4), RallySkid(3.5, 3.2, 0.4)];

    test('the clay ground replaces grass, road and curbs; skids and sparks stay live on top', () {
      final g = RallyClayGround();
      addTearDown(g.dispose);
      final c = _Rec();
      paintRallyTrack(c, phone, track, skids: skids, cars: cars, daylight: true, clay: g);
      expect(c.images, isNotEmpty);
      // One stroked path for the skids and one filled path for the tier 2 sparks.
      expect(c.paths.length, 2);
      expect(c.paths.first.style, PaintingStyle.stroke);
      expect(c.paths.last.color, rallySparkTier2.toARGB32());
      // The picture draws come first, the live marks after them.
      expect(c.order.indexOf('path'), greaterThan(c.order.lastIndexOf('image')));
    });

    test('with no clay cache nothing is cached and today\'s ground draws (switch off)', () {
      final c = _Rec();
      paintRallyTrack(c, phone, track, skids: skids, cars: cars, daylight: true);
      expect(c.images, isEmpty);
      expect(c.paths.length, greaterThan(10));
    });

    test('the cache is not rebuilt by successive paintRallyTrack frames', () {
      final g = RallyClayGround();
      addTearDown(g.dispose);
      paintRallyTrack(_Rec(), phone, track, clay: g);
      final built = g.buildCount;
      for (var i = 0; i < 3; i++) {
        paintRallyTrack(_Rec(), phone, track, skids: skids, cars: cars, time: i * 0.1, clay: g);
      }
      expect(g.buildCount, built);
    });
  });
}

/// A canvas that records image draws (with their destination, shifted by translates) and path draws, in order.
class _Rec implements Canvas {
  final order = <String>[];
  final images = <({Image image, Rect dst})>[];
  final paths = <({PaintingStyle style, int color})>[];
  final draws = <String>[];

  Offset _shift = Offset.zero;
  final _saved = <Offset>[];

  @override
  void save() => _saved.add(_shift);

  @override
  void restore() => _shift = _saved.removeLast();

  @override
  void translate(double dx, double dy) => _shift += Offset(dx, dy);

  @override
  void drawImageRect(Image image, Rect src, Rect dst, Paint paint) {
    draws.add('image');
    order.add('image');
    images.add((image: image, dst: dst.shift(_shift)));
  }

  @override
  void drawPath(Path path, Paint paint) {
    draws.add('path');
    order.add('path');
    paths.add((style: paint.style, color: paint.color.toARGB32()));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString();
    if (name.contains('draw')) {
      draws.add(name);
      order.add(name);
    }
    return null;
  }
}
