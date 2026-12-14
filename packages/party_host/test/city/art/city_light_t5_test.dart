// ignore_for_file: avoid_print
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_glow_field.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';

import '../../support/all_looks.dart';
import '../../support/toy_fonts.dart';
import 'city_art_support.dart';
import 'city_render_fixture.dart';

/// T5 of the lighting standard (docs/design/lighting.md, section 2 caps and T5): the City night board rendered twice
/// at TV size, lights off and lights on, with every light at its peak. Lift is the rise of HSV V = max(r,g,b) / 255.
/// The limits are written from the standard: 0.25 anywhere, 0.15 on pale ground (road cells and plaza), and no pixel
/// pushed from 235 or below to above 235 in any channel.
const _frameSize = Size(960, 540);
const _ratio = 2.0;
const _w = 1920;
const _h = 1080;
const _maxLift = 0.25;
const _maxPaleLift = 0.15;
const _channelLimit = 235;

/// The 235 rule covers what a light adds. Night flowers and berries are drawn at 255 on purpose, so the pixels
/// around them (anti-aliased edges) may cross 235 when a pool adds a few levels. Such a pixel is exempt only when it
/// lies within [_artEdgeReach] px of unlit art past 235 and the light adds at most [_artEdgeMaxAdd] levels in every
/// channel. The rim is a thin line, so its size is capped: 13 px were measured, 24 leaves room for a different
/// sparkle phase and no more.
const _artEdgeReach = 2;
const _artEdgeMaxAdd = 3;
const _maxArtEdgeExempt = 24;

/// True when [i] (a pixel index) lies within [_artEdgeReach] px of an unlit pixel with a channel above 235.
bool _nextToArtPastLimit(Uint8List unlit, int i) {
  final x = i % _w, y = i ~/ _w;
  for (var dy = -_artEdgeReach; dy <= _artEdgeReach; dy++) {
    for (var dx = -_artEdgeReach; dx <= _artEdgeReach; dx++) {
      final nx = x + dx, ny = y + dy;
      if (nx < 0 || ny < 0 || nx >= _w || ny >= _h) continue;
      final o = (ny * _w + nx) * 4;
      if (math.max(unlit[o], math.max(unlit[o + 1], unlit[o + 2])) > _channelLimit) return true;
    }
  }
  return false;
}

/// True when no channel of the pixel at byte offset [o] rose by more than [limit] levels.
bool _addsAtMost(Uint8List lit, Uint8List unlit, int o, int limit) {
  for (var c = 0; c < 3; c++) {
    if (lit[o + c] - unlit[o + c] > limit) return false;
  }
  return true;
}

final _key = GlobalKey();

/// Eight districts, every token on tile 5: every road is built far enough for all its lamps to be lit.
CitySnapshot _snapshot() {
  final board = boardFor(8);
  final tokens = [for (var i = 0; i < 8; i++) Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 5)];
  return fixtureSnapshot(board, tokens);
}

/// The pale mask: 1 where the physical pixel lies inside the diamond of a road cell or a plaza cell.
Uint8List _paleMask() {
  final stage = CityStage.fit(_frameSize);
  final mask = Uint8List(_w * _h);
  for (final cell in cityPaleCells) {
    final d = stage.diamond(cell);
    final cx = (d[0].dx + d[2].dx) / 2 * _ratio;
    final cy = (d[0].dy + d[2].dy) / 2 * _ratio;
    final rx = (d[1].dx - d[3].dx).abs() / 2 * _ratio;
    final ry = (d[2].dy - d[0].dy).abs() / 2 * _ratio;
    final x0 = (cx - rx).floor().clamp(0, _w - 1), x1 = (cx + rx).ceil().clamp(0, _w - 1);
    final y0 = (cy - ry).floor().clamp(0, _h - 1), y1 = (cy + ry).ceil().clamp(0, _h - 1);
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if ((x + 0.5 - cx).abs() / rx + (y + 0.5 - cy).abs() / ry <= 1) mask[y * _w + x] = 1;
      }
    }
  }
  return mask;
}

/// Renders the night board and returns its RGBA bytes and the glow rebuild count.
Future<({Uint8List rgba, int glowRebuilds})> _render(WidgetTester tester, {required bool lights}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    screen: Center(
      child: RepaintBoundary(
        key: _key,
        child: SizedBox.fromSize(
          size: _frameSize,
          child: CityMapView(snapshot: _snapshot(), lights: lights),
        ),
      ),
    ),
  );
  tester.view.physicalSize = _frameSize * _ratio;
  tester.view.devicePixelRatio = _ratio;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((p) => p.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, _frameSize, () {}, pixelRatio: _ratio);
  // The glow field and the built layer bake after the first frame; give them real time, then the 300 ms fade.
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump(const Duration(milliseconds: 600));
  expect(tester.takeException(), isNull);
  final rebuilds = (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_key));
  final rgba = (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _ratio);
    return (await image.toByteData())!.buffer.asUint8List();
  }))!;
  return (rgba: rgba, glowRebuilds: rebuilds);
}

void main() {
  setUpAll(loadLookFonts);
  tearDown(() => cityLightsAtPeak = false);

  testWidgets(
    'T5: with every light at its peak the night board lifts at most 0.25, 0.15 on pale ground, no channel past 235',
    timeout: const Timeout(Duration(seconds: 110)),
    (tester) async {
      cityLightsAtPeak = true;
      addTearDown(() => cityLightsAtPeak = false);
      final unlit = await _render(tester, lights: false);
      expect(unlit.glowRebuilds, 0, reason: 'lights off never builds the glow image');
      final lit = await _render(tester, lights: true);
      expect(lit.glowRebuilds, greaterThan(0), reason: 'guard: lights on builds the pools');
      expect(unlit.rgba.length, _w * _h * 4);
      expect(lit.rgba.length, _w * _h * 4);

      final pale = _paleMask();
      var maxLift = 0.0, maxPaleLift = 0.0, over = 0, overPale = 0, pushed = 0, exempt = 0, paleCount = 0;
      for (var i = 0; i < _w * _h; i++) {
        final o = i * 4;
        final mLit = math.max(lit.rgba[o], math.max(lit.rgba[o + 1], lit.rgba[o + 2]));
        final mUnlit = math.max(unlit.rgba[o], math.max(unlit.rgba[o + 1], unlit.rgba[o + 2]));
        final lift = (mLit - mUnlit) / 255;
        final onPale = pale[i] == 1;
        if (onPale) paleCount++;
        if (lift > maxLift) maxLift = lift;
        if (onPale && lift > maxPaleLift) maxPaleLift = lift;
        if (lift > (onPale ? _maxPaleLift : _maxLift) + 1e-9) {
          over++;
          if (onPale) overPale++;
        }
        if (mUnlit <= _channelLimit && mLit > _channelLimit) {
          if (_nextToArtPastLimit(unlit.rgba, i) && _addsAtMost(lit.rgba, unlit.rgba, o, _artEdgeMaxAdd)) {
            exempt++;
          } else {
            pushed++;
          }
        }
      }
      print(
        'T5 measured: maxLift=${maxLift.toStringAsFixed(4)} maxPaleLift=${maxPaleLift.toStringAsFixed(4)} '
        'pushedPast235=$pushed artEdgeExempt=$exempt overCap=$over (pale $overPale) paleMaskPx=$paleCount',
      );
      expect(paleCount, greaterThan(50000), reason: 'guard: the pale mask covers the roads and plaza');
      // The floor catches lights off on the lit side; it was set at half the measured 0.0824 (Dec 14).
      expect(
        maxLift,
        greaterThan(0.04),
        reason: 'guard: lights on lift some pixel above 0.04 (lights off on the lit side fails)',
      );
      expect(maxLift, lessThanOrEqualTo(_maxLift), reason: 'no pixel lifts more than 0.25 ($over over its cap)');
      expect(maxPaleLift, lessThanOrEqualTo(_maxPaleLift), reason: 'pale ground lifts at most 0.15 ($overPale over)');
      expect(pushed, 0, reason: 'no pixel goes from 235 or below to above 235 (art-edge pixels excepted)');
      expect(exempt, lessThanOrEqualTo(_maxArtEdgeExempt), reason: 'the art-edge exemption stays a thin rim');
    },
  );
}
