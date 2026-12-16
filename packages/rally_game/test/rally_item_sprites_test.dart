import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show PaintingStyle, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

/// Items from sprites (new look): each upright kind (bolt, shield, cone, rabbit) draws a shadow at its ground point and
/// the item lifted by today's bob or hop, scaled so it is as tall as today's code item. Pad, puddle and the warning
/// stripe stay code. With no items group the code items paint exactly as before.

final _stage = RallyStage.fit(const Size(1920, 1080));
const _tilePx = 256;

/// One sprite draw: which image, where it went.
typedef _Draw = ({ui.Image image, ui.Rect dst});

/// A canvas that records the sprite draws in order and the save/translate/scale/restore calls around them.
class _SpriteCanvas extends RecordingCanvas {
  final sprites = <_Draw>[];
  final ops = <String>[];

  @override
  void drawImageRect(ui.Image image, ui.Rect src, ui.Rect dst, ui.Paint paint) {
    sprites.add((image: image, dst: dst));
    ops.add('image');
  }

  @override
  void save() {
    ops.add('save');
    super.save();
  }

  @override
  void restore() {
    ops.add('restore');
    super.restore();
  }

  @override
  void translate(double dx, double dy) {
    ops.add('translate $dx $dy');
    super.translate(dx, dy);
  }

  @override
  void scale(double sx, [double? sy]) {
    ops.add('scale $sx ${sy ?? sx}');
  }
}

ui.Image _image(int w, int h) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint());
  final picture = recorder.endRecording();
  final image = picture.toImageSync(w, h);
  picture.dispose();
  return image;
}

/// The image heights of the fixture sprites, deliberately unlike today's code heights.
const _heights = {'bolt': 80, 'shield': 60, 'cone': 70, 'rabbit': 50};

/// An items group: every key (one image object each, so a draw names its key), item anchor (10, height) so the sprite's
/// bottom edge is the ground point, shadow anchor (10, 4).
({RallySpriteSet set, Map<String, ui.Image> images}) _fixtureItems() {
  final images = <String, ui.Image>{};
  Map<String, RallySprite> build(String set) {
    final map = <String, RallySprite>{};
    for (final entry in _heights.entries) {
      final item = images['$set/${entry.key}'] = _image(40, entry.value);
      map[entry.key] = (image: item, anchor: ui.Offset(10, entry.value.toDouble()));
      final shadow = images['$set/shadow_${entry.key}'] = _image(30, 8);
      map['shadow_${entry.key}'] = (image: shadow, anchor: const ui.Offset(10, 4));
    }
    return map;
  }

  final set = RallySpriteSet(day: build('day'), night: build('night'), tilePx: _tilePx);
  addTearDown(set.dispose);
  return (set: set, images: images);
}

RallyTrack _trackWith(List<RallyItemSpec> specs) => RallyTrack(
  id: 'probe',
  waypoints: RallyTrack.loopA.waypoints,
  items: specs,
  corners: const [],
  rabbitProgress: RallyTrack.loopA.rabbitProgress,
);

RallyView _oneItem(RallyItemKind kind, {double progress = 1, double lateral = 0}) =>
    RallyView(track: _trackWith([RallyItemSpec(kind, progress, lateral)]), time: 1.5, cars: const []);

RallyView _rabbitView() => RallyView(track: _trackWith(const []), time: 1.5, cars: const [], rabbitActive: true);

_SpriteCanvas _paint(
  RallyView view, {
  RallySpriteSet? sprites,
  bool daylight = false,
  double? lightTime,
  double carSize = 1,
  bool rabbitFacesLeft = false,
  RallyDetail detail = RallyDetail.normal,
}) {
  final canvas = _SpriteCanvas();
  paintRallyItems(
    canvas,
    _stage,
    view,
    detail: detail,
    time: view.time,
    lightTime: lightTime,
    daylight: daylight,
    carSize: carSize,
    sprites: sprites,
    rabbitFacesLeft: rabbitFacesLeft,
  );
  return canvas;
}

List<String> _signatures(RecordingCanvas c) => [for (final d in c.draws) d.signature];

/// Today's drawn height in px of [kind] (null is the rabbit, which is no item kind) at car size [size]: the bounds height
/// of its main fill path in the code paint.
double _codeHeight(RallyItemKind? kind, {double size = 1}) {
  final view = kind == null ? _rabbitView() : _oneItem(kind);
  final canvas = _SpriteCanvas();
  paintRallyItems(canvas, _stage, view, time: view.time, carSize: size);
  final fill = switch (kind) {
    RallyItemKind.bolt => CityPalette.gold,
    RallyItemKind.shield => CityPalette.sky,
    RallyItemKind.cone => CityPalette.warn,
    _ => CityPalette.paper,
  }.toARGB32();
  // The rabbit is one filled path of three ovals (body and two ears).
  return canvas.draws
      .firstWhere((d) => d.kind == RecKind.path && d.style == PaintingStyle.fill && d.color == fill)
      .bounds
      .height;
}

void main() {
  const keyOf = {RallyItemKind.bolt: 'bolt', RallyItemKind.shield: 'shield', RallyItemKind.cone: 'cone'};

  group('each kind maps to its key', () {
    test('rallyItemSpriteKey names bolt, shield, cone and rabbit; pad and puddle have none', () {
      expect(rallyItemSpriteKey(RallyItemKind.bolt), 'bolt');
      expect(rallyItemSpriteKey(RallyItemKind.shield), 'shield');
      expect(rallyItemSpriteKey(RallyItemKind.cone), 'cone');
      expect(rallyRabbitSpriteKey, 'rabbit');
      expect(rallyItemSpriteKey(RallyItemKind.pad), isNull);
      expect(rallyItemSpriteKey(RallyItemKind.puddle), isNull);
    });

    for (final entry in keyOf.entries) {
      for (final daylight in [true, false]) {
        test('${entry.value} draws its shadow then itself, ${daylight ? 'day' : 'night'} set', () {
          final fixture = _fixtureItems();
          final canvas = _paint(_oneItem(entry.key), sprites: fixture.set, daylight: daylight);
          final set = daylight ? 'day' : 'night';
          expect(canvas.sprites.map((s) => s.image).toList(), [
            fixture.images['$set/shadow_${entry.value}'],
            fixture.images['$set/${entry.value}'],
          ]);
          expect(canvas.paths, 0, reason: 'the sprite replaces every code path of the item');
        });
      }
    }

    test('the rabbit draws its shadow then itself and no code paths', () {
      final fixture = _fixtureItems();
      final canvas = _paint(_rabbitView(), sprites: fixture.set);
      expect(canvas.sprites.map((s) => s.image).toList(), [
        fixture.images['night/shadow_rabbit'],
        fixture.images['night/rabbit'],
      ]);
      expect(canvas.paths, 0);
    });

    test('a pad and a puddle stay code: same draws with sprites as without', () {
      final fixture = _fixtureItems();
      for (final kind in [RallyItemKind.pad, RallyItemKind.puddle]) {
        final off = _paint(_oneItem(kind));
        final on = _paint(_oneItem(kind), sprites: fixture.set);
        expect(on.sprites, isEmpty, reason: kind.name);
        expect(_signatures(on), _signatures(off), reason: kind.name);
      }
    });

    test('the warning stripe stays code with the rabbit on sprites', () {
      final fixture = _fixtureItems();
      final view = RallyView(track: _trackWith(const []), time: 1.5, cars: const [], rabbitWarningRemaining: 1);
      final off = _paint(view);
      final on = _paint(view, sprites: fixture.set);
      expect(on.sprites, isEmpty);
      expect(_signatures(on), _signatures(off));
    });
  });

  group('the shadow stays put while the item bobs', () {
    test('a bolt: the shadow is at the ground point both times; the bolt stands on it, lifted by 0.03 sin(3 t)', () {
      final fixture = _fixtureItems();
      final view = _oneItem(RallyItemKind.bolt);
      final at = rallyItemPosition(view.track, view.track.items[0]);
      final ground = _stage.project(at.dx, at.dy);
      final a = _paint(view, sprites: fixture.set, lightTime: 0);
      final b = _paint(view, sprites: fixture.set, lightTime: 0.5);
      expect(b.sprites[0].dst, a.sprites[0].dst, reason: 'the shadow does not move');
      // The item's bottom edge is its anchor: the ground point, lifted by the bob (in tile widths, index 0).
      final tile = _stage.tileWidth;
      expect(a.sprites[1].dst.bottom, closeTo(ground.dy - 0.03 * math.sin(0) * tile, 1e-6));
      expect(b.sprites[1].dst.bottom, closeTo(ground.dy - 0.03 * math.sin(1.5) * tile, 1e-6));
      expect(a.sprites[1].dst.bottom, isNot(closeTo(b.sprites[1].dst.bottom, 0.01)));
      expect(a.sprites[0].dst.center.dy, closeTo(ground.dy, 1e-6), reason: 'shadow anchor (10, 4) in an 8 px image');
    });

    test('a shield bobs the same way; at low detail nothing bobs', () {
      final fixture = _fixtureItems();
      final view = _oneItem(RallyItemKind.shield);
      final at = rallyItemPosition(view.track, view.track.items[0]);
      final ground = _stage.project(at.dx, at.dy);
      final b = _paint(view, sprites: fixture.set, lightTime: 0.5);
      expect(b.sprites[1].dst.bottom, closeTo(ground.dy - 0.03 * math.sin(1.5) * _stage.tileWidth, 1e-6));
      final low = _paint(view, sprites: fixture.set, lightTime: 0.5, detail: RallyDetail.low);
      expect(low.sprites[1].dst.bottom, closeTo(ground.dy, 1e-6));
    });

    test('a cone does not bob or lift', () {
      final fixture = _fixtureItems();
      final view = _oneItem(RallyItemKind.cone);
      final a = _paint(view, sprites: fixture.set, lightTime: 0);
      final b = _paint(view, sprites: fixture.set, lightTime: 0.5);
      expect(b.sprites.map((s) => s.dst).toList(), a.sprites.map((s) => s.dst).toList());
    });

    test('the rabbit hops by 0.12 |sin(9 t)| tile widths with its shadow fixed', () {
      final fixture = _fixtureItems();
      final view = _rabbitView();
      final p = view.track.pointAt(view.track.rabbitProgress);
      final ground = _stage.project(p.dx, p.dy);
      final canvas = _paint(view, sprites: fixture.set);
      expect(canvas.sprites[0].dst.center.dy, closeTo(ground.dy, 1e-6));
      expect(
        canvas.sprites[1].dst.bottom,
        closeTo(ground.dy - 0.12 * math.sin(1.5 * 9).abs() * _stage.tileWidth, 1e-6),
      );
    });
  });

  group('the rabbit mirrors', () {
    test('facing right (today) draws unmirrored', () {
      final fixture = _fixtureItems();
      final canvas = _paint(_rabbitView(), sprites: fixture.set);
      expect(canvas.ops.where((o) => o.startsWith('scale')), isEmpty);
    });

    test('facing left mirrors the shadow and rabbit about the ground point, inside a save and restore', () {
      final fixture = _fixtureItems();
      final view = _rabbitView();
      final p = view.track.pointAt(view.track.rabbitProgress);
      final ground = _stage.project(p.dx, p.dy);
      final canvas = _paint(view, sprites: fixture.set, rabbitFacesLeft: true);
      expect(canvas.ops, [
        'save',
        'translate ${ground.dx} 0.0',
        'scale -1.0 1.0',
        'translate ${-ground.dx} 0.0',
        'image',
        'image',
        'restore',
      ]);
    });

    test('a bolt is never mirrored', () {
      final fixture = _fixtureItems();
      final canvas = _paint(_oneItem(RallyItemKind.bolt), sprites: fixture.set, rabbitFacesLeft: true);
      expect(canvas.ops.where((o) => o.startsWith('scale')), isEmpty);
    });
  });

  group('drawn height matches today\'s code item within 10%', () {
    for (final size in [1.0, 0.5]) {
      for (final kind in <RallyItemKind?>[RallyItemKind.bolt, RallyItemKind.shield, RallyItemKind.cone, null]) {
        test('${kind?.name ?? 'rabbit'} at car size $size', () {
          final fixture = _fixtureItems();
          final view = kind == null ? _rabbitView() : _oneItem(kind);
          final canvas = _paint(view, sprites: fixture.set, carSize: size);
          final drawn = canvas.sprites[1].dst.height;
          final code = _codeHeight(kind, size: size);
          expect(code, greaterThan(10), reason: 'a real measurement');
          expect(drawn, closeTo(code, code * 0.1));
        });
      }
    }

    test('the sprite width keeps the image shape (one scale for both axes)', () {
      final fixture = _fixtureItems();
      final canvas = _paint(_oneItem(RallyItemKind.shield), sprites: fixture.set);
      final dst = canvas.sprites[1].dst;
      expect(dst.width / dst.height, closeTo(40 / 60, 1e-9));
    });
  });

  group('off is today\'s code', () {
    test('every kind and the rabbit draw the same with no items group as the code items', () {
      final view = RallyView(
        track: RallyTrack.loopA,
        time: 1.5,
        cars: const [],
        rabbitWarningRemaining: 1,
        rabbitActive: true,
      );
      final plain = RecordingCanvas();
      paintRallyItems(plain, _stage, view, time: 1.5);
      final off = _paint(view);
      expect(_signatures(off), _signatures(plain));
      expect(off.sprites, isEmpty);
      expect(plain.paths, greaterThan(20));
    });

    test('a group with a missing key draws that item as code', () {
      final partial = RallySpriteSet(day: const {}, night: const {}, tilePx: _tilePx);
      final view = _oneItem(RallyItemKind.bolt);
      final code = _paint(view);
      final on = _paint(view, sprites: partial);
      expect(_signatures(on), _signatures(code));
    });

    test('no shadow oval or outline stroke is drawn for a sprite item', () {
      final fixture = _fixtureItems();
      final canvas = _paint(_oneItem(RallyItemKind.shield), sprites: fixture.set);
      expect(canvas.draws.where((d) => d.kind != RecKind.image), isEmpty);
    });
  });
}
