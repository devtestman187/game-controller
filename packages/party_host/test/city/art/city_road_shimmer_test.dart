import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart' show CityLifeClock;
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_marks.dart' show cityDistrictInk, debugCityTextSink;
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import '../../support/pixels.dart';
import 'city_art_support.dart';
import 'city_look_support.dart';

/// Map motion mo4: a soft color band travels along each seated road, outer end to Plaza, on the overlay.
///
/// Expected values come from the plan (Design 3, mo4 tests), not from running the code:
/// - the band enters and leaves fully off the road, so a road shows no band at the start of its cycle;
/// - it moves from tile 0 (outer end) toward tile 4 (next to the Plaza);
/// - no tile's color jumps between two ticks 50 ms apart, wrap included (a pop would be tens of levels; the
///   band's own slope is a few);
/// - unseated roads and a missing clock leave the overlay as it is today;
/// - on the composited map the band lifts a built tile's value by at most 8 points (0.08 of the 0..1 scale) and the
///   road's mean channel stays at or below 235 with every lamp lit at night;
/// - the district labels keep 4.5:1 with the band at any point of its cycle.

const _size = ui.Size(960, 540);
const _w = 960;
const _h = 540;
const _tickMicros = 50000;
const _maxJump = 6;
const _tilesPerRoad = 5;
const _bakedFill = Color(0xFF2468CE);
const _minRatio = 4.5;
final _boundaryKey = GlobalKey();

ToyLook _look(bool day) => ToyLook.build(palette: day ? ToyPalette.sunny : ToyPalette.night, tv: true);

/// [players] players' roads with [built] tiles each, no tokens, strip or cone, so a probe reads the tile alone.
CityScene _scene(int players, Map<String, int> built) {
  final board = boardFor(players);
  final scene = CityScene.from(
    CitySnapshot(
      board: board,
      rules: CityRules.standard,
      tilesBuilt: built,
      tokens: [
        for (var i = 0; i < players; i++)
          Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: cityPlazaTileIndex),
      ],
      bolts: null,
      hasRoadworks: false,
    ),
  );
  return CityScene(roads: scene.roads, tokens: const [], gate: null, hasRoadworksCone: false, strip: const []);
}

ui.Image _baked() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder, ui.Offset.zero & _size).drawRect(ui.Offset.zero & _size, ui.Paint()..color = _bakedFill);
  return recorder.endRecording().toImageSync(_w, _h);
}

/// One frame of the overlay: [themes] given or not, at clock time [micros] (null: no clock at all).
Future<Uint8List> _frame(
  WidgetTester tester,
  CityScene scene, {
  Map<int, CityRoadTheme?>? themes,
  int? micros,
  bool day = false,
}) async {
  final clock = micros == null ? null : (CityLifeClock()..tick(Duration(microseconds: micros)));
  final baked = _baked();
  final painter = CityOverlayPainter(
    layout: CityLayout.compute(size: _size, board: standardBoard(), rules: CityRules.standard),
    scene: scene,
    look: _look(day),
    daylight: day,
    builtImage: baked,
    clock: clock,
    themes: themes,
  );
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _size);
    canvas.drawRect(ui.Offset.zero & _size, ui.Paint()..color = CityPalette.backdrop);
    painter.paint(canvas, _size);
    final image = await recorder.endRecording().toImage(_w, _h);
    final data = await image.toByteData();
    image.dispose();
    return Uint8List.fromList(data!.buffer.asUint8List());
  });
  baked.dispose();
  clock?.dispose();
  return bytes!;
}

/// The pixel 8 px below the centre of tile [index] of [roadId] in [bytes], as 0xRRGGBB.
int _probe(Uint8List bytes, String roadId, int index) {
  final c = CityStage.fit(_size).centreOf(cityRoadCells[roadId]![index]);
  return Pixels(bytes, _w).at(c.dx.round(), (c.dy + 8).round());
}

int _channelSum(int rgb) => (rgb >> 16 & 0xFF) + (rgb >> 8 & 0xFF) + (rgb & 0xFF);

Map<int, CityRoadTheme?> _themes(int players) => cityRoadThemes({for (var i = 0; i < players; i++) i: i});

void main() {
  const road0 = 'cog-hill';

  testWidgets('the band moves from the outer end to the Plaza and starts fully off the road', (tester) async {
    final scene = _scene(4, {road0: _tilesPerRoad});
    expect(scene.roads.firstWhere((r) => r.roadId == road0).seat, 0);
    final themes = _themes(4);
    final base = await _frame(tester, scene, themes: themes);
    final peakAt = List<double>.filled(_tilesPerRoad, -1);
    final peak = List<int>.filled(_tilesPerRoad, 0);
    var startGain = 0;
    for (var step = 0; step <= 70; step++) {
      final t = step * 0.1;
      final now = await _frame(tester, scene, themes: themes, micros: (t * 1e6).round());
      for (var i = 0; i < _tilesPerRoad; i++) {
        final gain = _channelSum(_probe(now, road0, i)) - _channelSum(_probe(base, road0, i));
        if (step == 0) startGain = math.max(startGain, gain.abs());
        if (gain > peak[i]) {
          peak[i] = gain;
          peakAt[i] = t;
        }
      }
    }
    debugPrint('mo4 band: peak gains $peak at times $peakAt, start gain $startGain');
    expect(startGain, lessThanOrEqualTo(2), reason: 'at the start of the cycle the band is off the road');
    for (var i = 0; i < _tilesPerRoad; i++) {
      expect(peak[i], greaterThanOrEqualTo(12), reason: 'tile $i shows the band at some time');
      if (i > 0) expect(peakAt[i], greaterThan(peakAt[i - 1]), reason: 'tile $i peaks after tile ${i - 1}');
    }
    expect(peakAt.last, lessThan(8.0), reason: 'the sweep finishes inside one period (6 to 8 s)');
  });

  testWidgets('no tile changes color by more than $_maxJump levels between ticks 50 ms apart, wrap included', (
    tester,
  ) async {
    final scene = _scene(4, {for (var i = 0; i < 4; i++) boardFor(4).districts[i].id: _tilesPerRoad});
    final themes = _themes(4);
    Uint8List? last;
    var worst = 0;
    var worstAt = '';
    // 8.2 s covers one full wrap of every road (periods 6 to 8 s).
    for (var micros = 0; micros <= 8200000; micros += _tickMicros) {
      final now = await _frame(tester, scene, themes: themes, micros: micros);
      if (last != null) {
        for (var r = 0; r < 4; r++) {
          final id = boardFor(4).districts[r].id;
          for (var i = 0; i < _tilesPerRoad; i++) {
            final gap = colourGap(_probe(now, id, i), _probe(last, id, i));
            if (gap > worst) {
              worst = gap;
              worstAt = '$id tile $i at ${micros / 1e6}s';
            }
          }
        }
      }
      last = now;
    }
    debugPrint('mo4 jump: worst step $worst levels ($worstAt)');
    expect(worst, lessThanOrEqualTo(_maxJump), reason: 'worst step at $worstAt');
  });

  testWidgets('unseated roads, and seated roads with no theme, are painted as before', (tester) async {
    final board = boardFor(4);
    final built = {for (var i = 0; i < 4; i++) board.districts[i].id: 3};
    // Two seated roads (seats 0 and 1) and two unseated; a theme is offered for every seat.
    final scene = _scene(2, built);
    final themes = {
      ...cityRoadThemes({0: 0, 1: 1, 2: 2, 3: 3}),
      1: null,
    };
    final plain = await _frame(tester, scene, micros: 3000000);
    final shimmer = await _frame(tester, scene, themes: themes, micros: 3000000);
    for (var i = 0; i < 3; i++) {
      expect(_probe(shimmer, board.districts[1].id, i), _probe(plain, board.districts[1].id, i), reason: 'no theme');
      expect(_probe(shimmer, board.districts[2].id, i), _probe(plain, board.districts[2].id, i), reason: 'unseated');
      expect(_probe(shimmer, board.districts[3].id, i), _probe(plain, board.districts[3].id, i), reason: 'unseated');
    }
    // The themed seated road does shimmer at some time of its cycle.
    var moved = false;
    for (var s = 0; s < 60 && !moved; s++) {
      final a = await _frame(tester, scene, themes: themes, micros: s * 100000);
      for (var i = 0; i < 3; i++) {
        if (_probe(a, board.districts[0].id, i) != _probe(plain, board.districts[0].id, i)) moved = true;
      }
    }
    expect(moved, isTrue, reason: 'seat 0 is seated and themed, so its band shows');
  });

  testWidgets('with no clock the overlay bytes are the same with or without themes', (tester) async {
    final scene = _scene(4, {for (var i = 0; i < 4; i++) boardFor(4).districts[i].id: _tilesPerRoad});
    final without = await _frame(tester, scene);
    final withThemes = await _frame(tester, scene, themes: _themes(4));
    expect(withThemes.length, without.length);
    var differing = 0;
    for (var i = 0; i < without.length; i++) {
      if (without[i] != withThemes[i]) differing++;
    }
    expect(differing, 0, reason: 'bytes that differ');
  });

  testWidgets('composite night map, all lamps lit: band gain at most 8 points, road mean at most 235, band visible', (
    tester,
  ) async {
    tester.view.physicalSize = lookSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpHostLook(
      tester,
      HostLook.tv,
      stillSky: false,
      overrides: [cityLifeProvider.overrideWithValue(true)],
      screen: Center(
        child: RepaintBoundary(
          key: _boundaryKey,
          child: SizedBox.fromSize(
            size: lookSize,
            child: CityMapView(snapshot: denseLookSnapshot(), slotOf: denseLookSlotOf, lampLit: (_, _) => 1.0),
          ),
        ),
      ),
    );
    tester.element(find.byType(CityMapView)).markNeedsBuild();
    await tester.pump();
    final painter = tester
        .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
        .map((paint) => paint.painter)
        .whereType<CityPainter>()
        .first;
    await untilBuilt(tester, painter.cache, lookSize, () {});
    // Bakes and the crossfade land in real time: pump until the overlay has finished fading in, 24 rounds at most.
    CityOverlayPainter overlayPainter() => tester
        .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
        .map((paint) => paint.painter)
        .whereType<CityOverlayPainter>()
        .first;
    var faded = false;
    for (var i = 0; i < 24 && !faded; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 50));
      final overlay = overlayPainter();
      faded = overlay.fadeFrom == null && overlay.fade == 1;
    }
    if (!faded) {
      fail('the overlay painter did not finish its fade within 24 rounds of 25 ms runAsync plus 50 ms pump');
    }
    final stage = lookStage();
    // The characters standing on the Plaza tiles bob over the road tiles next to them; those pixels move for their own
    // reasons, so samples under a character's box are left out.
    final feet = [
      for (final token in denseLookSnapshot().tokens)
        stage.centreOf(cityRoadCells[token.roadId]![token.tilePosition.clamp(0, cityPlazaTileIndex)]),
    ];
    bool underCharacter(Offset p) =>
        feet.any((f) => (p.dx - f.dx).abs() < 40 && p.dy - f.dy > -120 && p.dy - f.dy < 12);
    final samples = <(int, Offset)>[
      for (var seat = 0; seat < 8; seat++)
        for (final cell in builtCells(seat))
          for (final p in cellPoints(stage, cell, n: 5, skipCentre: true))
            if (!underCharacter(p)) (seat, p),
    ];
    final low = List<double>.filled(samples.length, 2);
    final high = List<double>.filled(samples.length, -1);
    var worstMean = 0.0;
    // 20 frames 0.5 s apart: every road's band passes (periods 6 to 8 s).
    for (var f = 0; f < 20; f++) {
      await tester.pump(const Duration(milliseconds: 500));
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
      final img = (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = (await image.toByteData())!;
        return LookImage(Uint8List.fromList(data.buffer.asUint8List()), image.width, image.height);
      }))!;
      for (var s = 0; s < samples.length; s++) {
        final c = img.blurredAt(samples[s].$2, radius: 2);
        final v = math.max(c.$1, math.max(c.$2, c.$3)) / 255;
        low[s] = math.min(low[s], v);
        high[s] = math.max(high[s], v);
      }
      for (var seat = 0; seat < 8; seat++) {
        final m = roadMean(img, stage, seat);
        worstMean = math.max(worstMean, math.max(m.$1, math.max(m.$2, m.$3)));
      }
    }
    var maxGain = 0.0;
    final swings = <String>[];
    for (var s = 0; s < samples.length; s++) {
      maxGain = math.max(maxGain, high[s] - low[s]);
      if (high[s] - low[s] > 0.08) {
        swings.add(
          'seat ${samples[s].$1} at ${samples[s].$2}: ${low[s].toStringAsFixed(2)}..${high[s].toStringAsFixed(2)}',
        );
      }
    }
    debugPrint('mo4 composite: ${swings.length} of ${samples.length} samples swing over 0.08: ${swings.take(12)}');
    debugPrint('mo4 composite: largest value swing $maxGain, largest road mean channel $worstMean');
    expect(maxGain, greaterThanOrEqualTo(0.02), reason: 'the band is visible on the composited map');
    expect(maxGain, lessThanOrEqualTo(0.08), reason: 'a built tile gains at most 8 points of value');
    expect(worstMean, lessThanOrEqualTo(235), reason: 'each channel of a road stays at or below 235');
  });

  for (final day in [false, true]) {
    testWidgets('${day ? 'day' : 'night'}: district labels keep 4.5:1 with the band anywhere in its cycle', (
      tester,
    ) async {
      final board = boardFor(4);
      final scene = _scene(4, {for (var i = 0; i < 4; i++) board.districts[i].id: _tilesPerRoad});
      final themes = _themes(4);
      const names = {'Cog Hill', 'Candy Harbor', 'Lantern Ridge', 'Pepper Park'};
      var worst = double.infinity;
      var checked = 0;
      for (var micros = 0; micros < 8000000; micros += 1000000) {
        final bytes = await _frame(tester, scene, themes: themes, micros: micros, day: day);
        final pixels = Pixels(bytes, _w);
        final boxes = <String, Rect>{};
        debugCityTextSink = (text, fontPx, box, {required isNumber}) {
          if (names.contains(text)) boxes[text] = box;
        };
        try {
          final clock = CityLifeClock()..tick(Duration(microseconds: micros));
          CityOverlayPainter(
            layout: CityLayout.compute(size: _size, board: standardBoard(), rules: CityRules.standard),
            scene: scene,
            look: _look(day),
            daylight: day,
            clock: clock,
            themes: themes,
          ).paint(ui.Canvas(ui.PictureRecorder()), _size);
          clock.dispose();
        } finally {
          debugCityTextSink = null;
        }
        expect(boxes.keys.toSet(), names, reason: 'all four district names are drawn');
        for (final entry in boxes.entries) {
          final backing = _padBacking(pixels, entry.value);
          expect(backing, isNotNull, reason: '${entry.key} has a pill backing to read');
          final ratio = _ratio(cityDistrictInk, backing!);
          worst = math.min(worst, ratio);
          checked++;
        }
      }
      debugPrint(
        'mo4 contrast ${day ? 'day' : 'night'}: $checked label reads, worst ratio ${worst.toStringAsFixed(2)}',
      );
      expect(worst, greaterThanOrEqualTo(_minRatio));
    });
  }
}

double _lum(Color c) {
  double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _ratio(Color a, Color b) {
  final x = _lum(a);
  final y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

/// The pill's own fill beside a label: the pixels 2.5 px left and right of the glyph box that are not ink-like.
/// The lowest-ratio one wins (the map_day_label_contrast_test method).
Color? _padBacking(Pixels pixels, Rect box) {
  Color? worst;
  var worstRatio = double.infinity;
  for (final at in [Offset(box.left - 2.5, box.center.dy), Offset(box.right + 2.5, box.center.dy)]) {
    final rgb = pixels.at(at.dx.floor(), at.dy.floor());
    final c = Color(0xFF000000 | rgb);
    if (colourGap(rgb, argb(cityDistrictInk)) <= 40) continue;
    final r = _ratio(cityDistrictInk, c);
    if (r < worstRatio) {
      worstRatio = r;
      worst = c;
    }
  }
  return worst;
}
