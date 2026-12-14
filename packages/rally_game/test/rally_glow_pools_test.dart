import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

/// Lighting standard T5 for the Rally lamp pools (L3b-2): the pools are the shared ToyGlowFieldImage, so the numbers
/// below are the standard's literals (lighting.md section 2 Caps and T5), not values read back from the code.
///
/// The field is 14 tiles of 4 texels, so 56 by 56 RGBA bytes, premultiplied.

const _side = 56;
const _texels = 4;

/// The standard's literals: no channel above 235; a texel lifts at most 63/255 (25 percent, byte cap 63); a 2x2-tile
/// window is 8 by 8 texels.
const _channelMax = 235;
const _liftByte = 63;
const _windowTexels = 2 * _texels;

final _items = rallyScenery(RallyTrack.loopA);

Future<Uint8List> _rgba(WidgetTester tester, ui.Image image) async {
  final data = await tester.runAsync(() => image.toByteData());
  return data!.buffer.asUint8List();
}

Future<RallyLightPools> _pools(WidgetTester tester, {ToyTime time = ToyTime.night}) async {
  final pools = RallyLightPools();
  addTearDown(pools.dispose);
  await tester.runAsync(() => pools.update(_items, time: time));
  return pools;
}

/// The straight RGBA pixels of the board's scenery over the night backdrop, with the pools on or off. The scenery glow
/// (the flower and berry halos and the lamp glow) is on in both, so the difference is what the pools add on top of it.
Future<Uint8List> _board(WidgetTester tester, {required bool lit}) async {
  const size = ui.Size(960, 540);
  final stage = RallyStage.fit(size);
  final pools = RallyLightPools();
  addTearDown(pools.dispose);
  if (lit) await tester.runAsync(() => pools.update(_items));
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(ui.Offset.zero & size, ui.Paint()..color = const ui.Color(0xFF241C5E));
  if (lit) pools.paint(canvas, stage, _items);
  paintRallyScenery(canvas, stage, _items, withGlow: true);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(size.width.toInt(), size.height.toInt());
  picture.dispose();
  final data = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.rawStraightRgba));
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  group('T5 lamp pools on the shared glow field', () {
    testWidgets('the pool image is the 14-tile field: 56 by 56, with gold pools in it', (tester) async {
      final pools = await _pools(tester);
      final image = pools.image!;
      expect((image.width, image.height), (_side, _side));
      final rgba = await _rgba(tester, image);
      var lit = 0;
      for (var o = 0; o < rgba.length; o += 4) {
        if (rgba[o + 3] > 0) {
          lit++;
          expect(rgba[o], greaterThanOrEqualTo(rgba[o + 2]), reason: 'a warm gold pool: red at least blue');
        }
      }
      expect(lit, greaterThan(0));
    });

    testWidgets('channel max is 235 or less', (tester) async {
      final pools = await _pools(tester);
      final rgba = await _rgba(tester, pools.image!);
      var most = 0;
      for (final v in rgba) {
        if (v > most) most = v;
      }
      expect(most, lessThanOrEqualTo(_channelMax));
    });

    testWidgets('no texel lifts more than 63 of 255, and a lamp centre reaches that cap', (tester) async {
      final pools = await _pools(tester);
      final rgba = await _rgba(tester, pools.image!);
      var most = 0;
      for (var o = 3; o < rgba.length; o += 4) {
        if (rgba[o] > most) most = rgba[o];
      }
      expect(most, _liftByte, reason: 'strength 0.9 at a lamp centre is capped at 63');
    });

    testWidgets('the worst 2x2-tile window holds at most 64 texels at the cap', (tester) async {
      final pools = await _pools(tester);
      final rgba = await _rgba(tester, pools.image!);
      var worst = 0;
      // Every 2x2-tile window, stepped by half a tile.
      for (var wy = 0; wy <= _side - _windowTexels; wy += _texels ~/ 2) {
        for (var wx = 0; wx <= _side - _windowTexels; wx += _texels ~/ 2) {
          var sum = 0;
          for (var iy = wy; iy < wy + _windowTexels; iy++) {
            for (var ix = wx; ix < wx + _windowTexels; ix++) {
              sum += rgba[(iy * _side + ix) * 4 + 3];
            }
          }
          if (sum > worst) worst = sum;
        }
      }
      expect(worst, lessThanOrEqualTo(_windowTexels * _windowTexels * _liftByte));
    });

    testWidgets('the pools lift no pixel of the finished board, halos under them, by more than 0.25', (tester) async {
      final off = await _board(tester, lit: false);
      final on = await _board(tester, lit: true);
      var worst = 0;
      for (var o = 0; o < on.length; o += 4) {
        int v(Uint8List p) => [p[o], p[o + 1], p[o + 2]].reduce((a, b) => a > b ? a : b);
        final lift = v(on) - v(off);
        if (lift > worst) worst = lift;
        // Art drawn past 235 keeps its own value; at its edge a light adds at most 3 levels (lighting.md Caps).
        for (var c = 0; c < 3; c++) {
          final limit = off[o + c] > _channelMax ? off[o + c] + 3 : _channelMax;
          if (on[o + c] > limit) fail('pixel at byte $o channel $c: ${on[o + c]} over $limit (unlit ${off[o + c]})');
        }
      }
      // 0.25 of 255 is 63.75; the standard allows 3 levels at the edge of art.
      expect(worst, lessThanOrEqualTo(_liftByte + 3));
      expect(worst, greaterThan(0), reason: 'the board with pools really differs from the one without');
    });

    testWidgets('the image is rebuilt only on a change', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      await tester.runAsync(() => pools.update(_items));
      expect(pools.builds, 1);
      final first = pools.image;
      await tester.runAsync(() async {
        for (var i = 0; i < 5; i++) {
          await pools.update(_items);
        }
      });
      expect(pools.builds, 1, reason: 'six frames of the same lit set, one build');
      expect(identical(pools.image, first), isTrue);
      // Trees and bushes are not lit things: adding or moving them changes nothing.
      await tester.runAsync(() => pools.update([..._items, const RallySceneryItem(RallySceneryKind.tree, 1, 1)]));
      expect(pools.builds, 1);
      // A moved lamp is a change.
      await tester.runAsync(
        () => pools.update([
          for (final i in _items) i.kind == RallySceneryKind.lamp ? RallySceneryItem(i.kind, i.tx + 1, i.ty) : i,
        ]),
      );
      expect(pools.builds, 2);
    });

    testWidgets('a day, night, day sequence ends on a fresh day image', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      await tester.runAsync(() => pools.update(_items, time: ToyTime.day));
      final firstDay = pools.image!;
      await tester.runAsync(() => pools.update(_items));
      final night = pools.image!;
      expect(identical(night, firstDay), isFalse);
      expect(firstDay.debugDisposed, isTrue, reason: 'the replaced image is freed');
      final nightBytes = await _rgba(tester, night);
      expect(nightBytes.any((b) => b != 0), isTrue, reason: 'the night image holds the pools');
      await tester.runAsync(() => pools.update(_items, time: ToyTime.day));
      final day = pools.image!;
      expect(identical(day, night), isFalse, reason: 'a fresh image, not the night one');
      expect(night.debugDisposed, isTrue);
      expect(pools.builds, 3, reason: 'each flip rebuilds once');
      final dayBytes = await _rgba(tester, day);
      expect(dayBytes.every((b) => b == 0), isTrue, reason: 'no pools by day');
    });
  });
}
