import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_pond.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:toy_look/toy_look.dart';

/// Map redesign 4d1: each static day shadow (houses, big trees, pond rim) is #3B3A8C at 35% over whatever lies under
/// it, and is never blurred. Each painter has a `shadows` switch (default on, day only), so a picture with and a picture
/// without can be compared over a flat grass square. Expected values are literals worked out by hand.

const _size = Size(1920, 1080);
const _grass = Color(0xFF5CCB5F);

/// #3B3A8C at 35% (alpha 89 of 255 = 0.349) over a base colour, per channel: base * 0.651 + shadow * 0.349.
(int, int, int) _under((int, int, int) base) => (
  (base.$1 * 0.651 + 59 * 0.349).round(),
  (base.$2 * 0.651 + 58 * 0.349).round(),
  (base.$3 * 0.651 + 140 * 0.349).round(),
);

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

class _Img {
  _Img(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;
  (int, int, int) at(int x, int y) {
    final i = (y * width + x) * 4;
    return (rgba[i], rgba[i + 1], rgba[i + 2]);
  }
}

/// Draws [draw] over a flat grass square and reads the pixels.
Future<_Img> _render(WidgetTester tester, void Function(Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawRect(Offset.zero & _size, Paint()..color = _grass);
  draw(canvas);
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(_size.width.round(), _size.height.round()));
  final data = await tester.runAsync(() => image!.toByteData());
  final result = _Img(Uint8List.fromList(data!.buffer.asUint8List()), image!.width, image.height);
  image.dispose();
  picture.dispose();
  return result;
}

bool _close((int, int, int) a, (int, int, int) b, int tolerance) =>
    (a.$1 - b.$1).abs() <= tolerance && (a.$2 - b.$2).abs() <= tolerance && (a.$3 - b.$3).abs() <= tolerance;

/// Compares the picture with shadows against the one without. A changed pixel is "full" when it is the 35% violet over
/// what was there, else "partial" (an anti-aliased edge). A partial pixel of a sharp edge has both a full pixel and an
/// untouched pixel within 2 px of it; a blurred edge has partial pixels in its middle that have neither. [sharpShare] is
/// the share of partial pixels that have both.
({int changed, int full, double sharpShare}) _measure(_Img without, _Img withShadow) {
  const reach = 2;
  final state = List<int>.filled(without.width * without.height, 0); // 0 untouched, 1 full, 2 partial
  var changed = 0, full = 0;
  for (var y = 0; y < without.height; y++) {
    for (var x = 0; x < without.width; x++) {
      final a = without.at(x, y), b = withShadow.at(x, y);
      if (a == b) continue;
      changed++;
      if (_close(b, _under(a), 3)) {
        full++;
        state[y * without.width + x] = 1;
      } else {
        state[y * without.width + x] = 2;
      }
    }
  }
  var partial = 0, sharp = 0;
  for (var y = 0; y < without.height; y++) {
    for (var x = 0; x < without.width; x++) {
      if (state[y * without.width + x] != 2) continue;
      partial++;
      var sawFull = false, sawUntouched = false;
      for (var dy = -reach; dy <= reach; dy++) {
        for (var dx = -reach; dx <= reach; dx++) {
          final nx = x + dx, ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= without.width || ny >= without.height) continue;
          final s = state[ny * without.width + nx];
          if (s == 1) sawFull = true;
          if (s == 0) sawUntouched = true;
        }
      }
      if (sawFull && sawUntouched) sharp++;
    }
  }
  return (changed: changed, full: full, sharpShare: partial == 0 ? 1.0 : sharp / partial);
}

void _expectVioletAndSharp(
  ({int changed, int full, double sharpShare}) m, {
  required int minFull,
  required String why,
}) {
  expect(m.full, greaterThan(minFull), reason: 'a shadow of the full 35% violet is painted: $why $m');
  expect(m.full / m.changed, greaterThan(0.6), reason: 'most of what changed is the 35% violet: $why $m');
  expect(m.sharpShare, greaterThan(0.85), reason: 'the shadow edge is sharp, not blurred: $why $m');
}

/// The districts at the right and bottom corners of the board (grid x 11 and up).
const _shadowFallsOffBoard = {'candy-harbour', 'pepper-park'};

void main() {
  final stage = CityStage.fit(_size);

  group('houses', () {
    for (final corner in cityDistrictBlocks.keys) {
      testWidgets('the houses of $corner cast a sharp violet shadow by day', (tester) async {
        final off = await _render(
          tester,
          (c) => paintCityDistrict(c, stage, corner, _look(), daylight: true, shadows: false),
        );
        final on = await _render(tester, (c) => paintCityDistrict(c, stage, corner, _look(), daylight: true));
        final m = _measure(off, on);
        if (_shadowFallsOffBoard.contains(corner)) {
          // The sun is up and to the left, so the shadows fall right and down: the districts on the right and bottom
          // edges of the board throw theirs over the edge, and the board's clip leaves almost nothing on the ground.
          expect(m.changed, lessThan(150), reason: '$corner: the shadow is clipped at the board edge $m');
        } else {
          _expectVioletAndSharp(m, minFull: 150, why: corner);
        }
      });
    }

    testWidgets('no house shadow when the day flag is off (night)', (tester) async {
      for (final corner in cityDistrictBlocks.keys) {
        final off = await _render(tester, (c) => paintCityDistrict(c, stage, corner, _look(), shadows: false));
        final on = await _render(tester, (c) => paintCityDistrict(c, stage, corner, _look()));
        expect(_measure(off, on).changed, 0, reason: '$corner night picture is the picture without shadows');
      }
    });
  });

  group('big trees', () {
    testWidgets('the big trees cast a sharp violet shadow by day', (tester) async {
      final off = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: true, shadows: false));
      final on = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: true));
      _expectVioletAndSharp(_measure(off, on), minFull: 600, why: 'big trees');
    });

    testWidgets('night trees are unchanged by the switch', (tester) async {
      final off = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: false, shadows: false));
      final on = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: false));
      expect(_measure(off, on).changed, 0);
    });
  });

  group('pond', () {
    testWidgets('the pond rim casts a sharp violet shadow by day', (tester) async {
      final off = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: true, shadows: false));
      final on = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: true));
      _expectVioletAndSharp(_measure(off, on), minFull: 150, why: 'pond');
    });

    testWidgets('the night pond is unchanged by the switch', (tester) async {
      final off = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: false, shadows: false));
      final on = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: false));
      expect(_measure(off, on).changed, 0);
    });
  });
}
