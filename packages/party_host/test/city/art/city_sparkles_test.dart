import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_sparkles.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// The map sparkles (map-redesign 3d): 2 per big tree and 3 over the pond, one drawAtlas call a frame, twinkling at
/// most twice a second, and one still frame when no clock runs.
CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

typedef _Placement = ({double scos, double ssin, double tx, double ty});
typedef _Atlas = ({int entries, List<ui.Color> colours, List<_Placement> placements});

/// A canvas that keeps the entry count, the colour list and each placement (the RSTransform as a record, since
/// RSTransform has no value equality) of each drawAtlas call; every other call is ignored.
class _AtlasRecorder implements ui.Canvas {
  final atlasCalls = <_Atlas>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #drawAtlas) {
      final transforms = invocation.positionalArguments[1] as List<ui.RSTransform>;
      final colours = invocation.positionalArguments[3] as List<ui.Color>;
      atlasCalls.add((
        entries: transforms.length,
        colours: colours,
        placements: [for (final t in transforms) (scos: t.scos, ssin: t.ssin, tx: t.tx, ty: t.ty)],
      ));
    }
    return null;
  }
}

Future<void> _pumpMap(WidgetTester tester, {required bool life, required bool disableAnimations}) async {
  final board = standardBoard();
  final snapshot = CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: {for (final district in board.districts) district.id: 1},
    tokens: const [],
    bolts: const Bolts({}),
    hasRoadworks: false,
  );
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: tvSize,
    stillSky: !life,
    overrides: [cityLifeProvider.overrideWithValue(life)],
    screen: MediaQuery(
      data: MediaQueryData(size: tvSize, disableAnimations: disableAnimations),
      child: CityMapView(snapshot: snapshot),
    ),
  );
  final mapPainter = tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, mapPainter.cache, tvSize, () {});
  await tester.pump();
}

Finder get _lifePaint => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CityLifePainter);

CityLifePainter _lifePainter(WidgetTester tester) => tester.widget<CustomPaint>(_lifePaint).painter! as CityLifePainter;

/// Paints the map's life painter as it is now (at its clock's time) and returns the one sparkle drawAtlas call.
_Atlas _paintSparkles(WidgetTester tester) {
  final canvas = _AtlasRecorder();
  _lifePainter(tester).paint(canvas, tvSize);
  expect(canvas.atlasCalls.length, 1);
  return canvas.atlasCalls.single;
}

void main() {
  test('two sparkles on each of the 4 big trees and three over the pond', () {
    final sparkles = citySparkles(_layout().stage);
    final perLandmark = <int, int>{};
    for (final s in sparkles) {
      perLandmark.update(s.landmark, (n) => n + 1, ifAbsent: () => 1);
    }
    expect(perLandmark, {0: 2, 1: 2, 2: 2, 3: 2, 4: 3});
    expect(sparkles.length, 11);
  });

  test('all sparkles go in one drawAtlas call per frame: 11 stars by day, 22 entries at night (star and halo)', () {
    final layout = _layout();
    for (final daylight in [true, false]) {
      final canvas = _AtlasRecorder();
      CityLifePainter(layout: layout, daylight: daylight).paint(canvas, tvSize);
      expect(canvas.atlasCalls.length, 1, reason: 'daylight: $daylight');
      expect(canvas.atlasCalls.single.entries, daylight ? 11 : 22, reason: 'daylight: $daylight');
    }
  });

  test('the state holds inside a 0.5 s bucket and changes at most twice a second', () {
    final field = CitySparkleField(_layout().stage);
    expect(field.at(0.1).alphas, field.at(0.45).alphas);
    var changes = 0;
    var previous = field.at(0).alphas;
    for (var i = 1; i <= 240; i++) {
      final now = field.at(i / 60).alphas;
      if (!listEquals(now, previous)) changes++;
      previous = now;
    }
    // Four seconds at 60 frames a second: between 1 and 8 changes (at most 2 a second).
    expect(changes, inInclusiveRange(1, 8));
    // One working-out per bucket: buckets 0 to 8 over the four seconds.
    expect(field.recomputes, lessThanOrEqualTo(9));
  });

  testWidgets('with disableAnimations the map has no clock: the sparkles are frozen, the same at two clock times', (
    tester,
  ) async {
    await _pumpMap(tester, life: true, disableAnimations: true);
    expect(_lifePainter(tester).clock, isNull);
    final first = _paintSparkles(tester);
    await tester.pump(const Duration(seconds: 1));
    final second = _paintSparkles(tester);
    expect(first.entries, greaterThan(0));
    expect(second.entries, first.entries);
    expect(second.placements, first.placements);
    expect(second.colours, first.colours);
  });

  testWidgets('with animations on the same sparkles change: their colours differ between two clock times', (
    tester,
  ) async {
    await _pumpMap(tester, life: true, disableAnimations: false);
    expect(_lifePainter(tester).clock, isNotNull);
    final first = _paintSparkles(tester);
    await tester.pump(const Duration(seconds: 1));
    final second = _paintSparkles(tester);
    expect(listEquals(second.colours, first.colours), isFalse);
    // The sparkles stay where they are; only their twinkle moves.
    expect(second.placements, first.placements);
  });
}
