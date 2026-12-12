import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart' show citySeatOf;
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_slot_map.dart' show citySeatSlots;
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart' show boardOf;
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// The two optional hooks of CityMapView (startseq slice 1): `dusk`, a navy tint between the static map and the life
/// layer, and `lampLit`, a per-lamp level that replaces the built-count rule. Both are off by default.

const _size = Size(960, 540);
final _boundaryKey = GlobalKey();

/// A seated token on each of the four corners (so a built count shows) and the given built counts.
CitySnapshot _snapshot(Map<String, int> built) {
  final board = boardOf(CityRules.standard);
  return CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: built,
    tokens: [
      for (final corner in CityRules.standard.corners) Token(playerId: 'p$corner', roadId: corner, tilePosition: 0),
    ],
    bolts: null,
    hasRoadworks: false,
  );
}

CityLayout _layout(CitySnapshot snapshot) =>
    CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);

typedef _LampLit = double Function(String roadId, int tileIndex);

/// Pumps the map in a RepaintBoundary at 960x540. The returned notifier holds the `lampLit` the map is given; change
/// its value to rebuild the same map in place with a new override.
Future<ValueNotifier<_LampLit?>> _pump(
  WidgetTester tester,
  CitySnapshot snapshot, {
  bool dusk = false,
  _LampLit? lampLit,
  bool life = false,
}) async {
  final lamp = ValueNotifier<_LampLit?>(lampLit);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    // The sky animates unless it is still; with the map clock running pumpAndSettle would never end.
    stillSky: !life,
    overrides: [cityLifeProvider.overrideWithValue(life)],
    screen: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: _size,
          child: ValueListenableBuilder<_LampLit?>(
            valueListenable: lamp,
            builder: (context, value, _) => CityMapView(snapshot: snapshot, dusk: dusk, lampLit: value),
          ),
        ),
      ),
    ),
  );
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  final painter = _mapPainter(tester);
  await untilBuilt(tester, painter.cache, _size, () {});
  await tester.pump();
  return lamp;
}

CityPainter _mapPainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityPainter>()
    .first;

CityLifePainter _lifePainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityLifePainter>()
    .single;

/// The raw RGBA bytes of the boundary at one pixel per logical px.
Future<({Uint8List rgba, int width})> _pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final result = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData())!;
    return (rgba: data.buffer.asUint8List(), width: image.width);
  });
  return result!;
}

({int r, int g, int b}) _at(({Uint8List rgba, int width}) img, Offset p) {
  final i = (p.dy.round() * img.width + p.dx.round()) * 4;
  return (r: img.rgba[i], g: img.rgba[i + 1], b: img.rgba[i + 2]);
}

double _luma(({Uint8List rgba, int width}) img) {
  var sum = 0.0;
  for (var i = 0; i < img.rgba.length; i += 4) {
    sum += 0.299 * img.rgba[i] + 0.587 * img.rgba[i + 1] + 0.114 * img.rgba[i + 2];
  }
  return sum / (img.rgba.length / 4);
}

bool _isGold(({int r, int g, int b}) c) => _isColour(c, CityPalette.gold);

bool _isColour(({int r, int g, int b}) c, Color colour) =>
    (c.r - (colour.r * 255).round()).abs() <= 3 &&
    (c.g - (colour.g * 255).round()).abs() <= 3 &&
    (c.b - (colour.b * 255).round()).abs() <= 3;

/// The lamp light of the road's theme: the lamp heads of a seated road take it, not the gold (map redesign 2c-b).
Color _lampHexOf(CitySnapshot snapshot, String roadId) =>
    cityRoadThemes(citySeatSlots(snapshot))[citySeatOf(roadId)]!.lampHex;

void main() {
  group('defaults (hooks off)', () {
    testWidgets('the view has no tint layer and hands the life painter no lamp override', (tester) async {
      await _pump(tester, _snapshot(const {}));
      expect(find.byKey(const ValueKey('city-dusk-tint')), findsNothing);
      expect(_lifePainter(tester).lampLit, isNull);
    });

    testWidgets('a lamp lights from the built count exactly as before: built 3 lights tiles 0 and 2 of cog-hill', (
      tester,
    ) async {
      final snapshot = _snapshot(const {'cog-hill': 3});
      await _pump(tester, snapshot);
      final painter = _lifePainter(tester);
      final lit = {
        for (final lamp in cityLampFrame(
          0,
          _layout(snapshot),
          painter.built,
          painter.litSince,
          lampLit: painter.lampLit,
        ))
          if (lamp.lit) cityLampKey(lamp.roadId, lamp.tileIndex),
      };
      expect(lit, {
        for (final s in cityLampSpots())
          if (s.roadId == 'cog-hill' && s.tileIndex < 3) cityLampKey(s.roadId, s.tileIndex),
      });
    });
  });

  group('dusk', () {
    testWidgets('dusk on darkens the static map toward navy but not to black', (tester) async {
      final snapshot = _snapshot(const {});
      await _pump(tester, snapshot);
      final day = await _pixels(tester);
      await _pump(tester, snapshot, dusk: true);
      final dusk = await _pixels(tester);
      final dayLuma = _luma(day);
      final duskLuma = _luma(dusk);
      // Darker over the whole map, nowhere near black.
      expect(duskLuma, lessThan(dayLuma * 0.9));
      expect(duskLuma, greaterThan(dayLuma * 0.3));
      // A static-only spot (a tile on no road, district or prop) moves halfway to navy (18, 30, 78): each channel is
      // the mean of the day channel and the navy channel.
      final spot = _layout(snapshot).stage.centreOf((gx: 6, gy: 0));
      final before = _at(day, spot);
      final after = _at(dusk, spot);
      expect(after.r, closeTo((before.r + 18) / 2, 4));
      expect(after.g, closeTo((before.g + 30) / 2, 4));
      expect(after.b, closeTo((before.b + 78) / 2, 4));
    });

    testWidgets('the lamps glow above the tint: a lit lamp head is the same gold with and without dusk', (
      tester,
    ) async {
      final snapshot = _snapshot(const {'cog-hill': 6});
      final lamp = cityLampFrame(0, _layout(snapshot), const {'cog-hill': 6}, const {}).firstWhere((l) => l.lit);
      await _pump(tester, snapshot);
      final day = await _pixels(tester);
      await _pump(tester, snapshot, dusk: true);
      final dusk = await _pixels(tester);
      final hex = _lampHexOf(snapshot, lamp.roadId);
      expect(_isColour(_at(day, lamp.head), hex), isTrue, reason: 'lit lamp head by day');
      expect(_isColour(_at(dusk, lamp.head), hex), isTrue, reason: 'lit lamp head at dusk, above the tint');
    });

    testWidgets('the tint sits between the static layer and the life layer', (tester) async {
      await _pump(tester, _snapshot(const {}), dusk: true);
      final tint = find.byKey(const ValueKey('city-dusk-tint'));
      expect(tint, findsOneWidget);
      final stack = tester.widget<Stack>(
        find.descendant(of: find.byType(CityMapView), matching: find.byType(Stack)).first,
      );
      int indexOfPainter<T>() => stack.children.indexWhere(
        (child) => find
            .descendant(of: find.byWidget(child), matching: find.byType(CustomPaint))
            .evaluate()
            .any((e) => (e.widget as CustomPaint).painter is T),
      );
      final tintIndex = stack.children.indexWhere((child) => child.key == const ValueKey('city-dusk-tint'));
      expect(tintIndex, greaterThan(indexOfPainter<CityPainter>()));
      expect(tintIndex, lessThan(indexOfPainter<CityLifePainter>()));
    });
  });

  group('lampLit', () {
    testWidgets('override 1 lights a lamp on an unbuilt road; override 0 darkens a lamp on a built road', (
      tester,
    ) async {
      final snapshot = _snapshot(const {'cog-hill': 6});
      final layout = _layout(snapshot);
      // Pepper Park is unbuilt but forced lit; Cog Hill is built but forced dark.
      double level(String roadId, int tileIndex) => roadId == 'pepper-park' ? 1.0 : 0.0;
      await _pump(tester, snapshot, lampLit: level);
      final painter = _lifePainter(tester);
      expect(painter.lampLit, isNotNull);
      final lamps = cityLampFrame(0, layout, painter.built, painter.litSince, lampLit: painter.lampLit);
      expect(lamps.where((l) => l.roadId == 'pepper-park'), isNotEmpty);
      expect(lamps.where((l) => l.roadId == 'pepper-park').every((l) => l.lit), isTrue);
      expect(lamps.where((l) => l.roadId == 'cog-hill'), isNotEmpty);
      expect(lamps.where((l) => l.roadId == 'cog-hill').every((l) => !l.lit), isTrue);
      final pixels = await _pixels(tester);
      final lit = lamps.firstWhere((l) => l.roadId == 'pepper-park');
      final dark = lamps.firstWhere((l) => l.roadId == 'cog-hill');
      expect(
        _isColour(_at(pixels, lit.head), _lampHexOf(snapshot, 'pepper-park')),
        isTrue,
        reason: 'forced-lit lamp head is its road theme lamp colour',
      );
      expect(_isGold(_at(pixels, dark.head)), isFalse, reason: 'forced-dark lamp head is not gold');
    });

    testWidgets('a fraction dims the glow: 0.5 gives half the alpha of 1', (tester) async {
      final layout = _layout(_snapshot(const {}));
      final full = cityLampFrame(0, layout, const {}, const {}, lampLit: (_, _) => 1.0).first;
      final half = cityLampFrame(0, layout, const {}, const {}, lampLit: (_, _) => 0.5).first;
      expect(full.lit, isTrue);
      expect(half.lit, isTrue);
      expect(half.glowAlpha, closeTo(full.glowAlpha * 0.5, 1e-9));
    });

    testWidgets('a lamp that goes from 0 to lit while the map lives starts its flare', (tester) async {
      final snapshot = _snapshot(const {});
      final lamp = await _pump(tester, snapshot, life: true, lampLit: (_, _) => 0.0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_lifePainter(tester).litSince, isEmpty);
      lamp.value = (String road, int i) => road == 'cog-hill' ? 1.0 : 0.0;
      await tester.pump(const Duration(milliseconds: 100));
      final since = _lifePainter(tester).litSince;
      final cogLamps = cityLampSpots().where((s) => s.roadId == 'cog-hill');
      expect(since.keys.toSet(), {for (final s in cogLamps) cityLampKey(s.roadId, s.tileIndex)});
    });
  });
}
