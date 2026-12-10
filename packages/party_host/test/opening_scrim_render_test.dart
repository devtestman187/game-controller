import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_opening_layer.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart' show CityOverlayPainter, cityTokenHeadUnits;
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/ui/opening_scrim.dart';

import 'support/opening_pump.dart';
import 'support/toy_fonts.dart';

/// Polish C2: the guide cards dim everything but what they describe. Each test renders a card twice in one test, the
/// scrim on and off, and compares pixels. The pictures go to build/polish-c/ for a person to look at.
const _folder = 'build/polish-c';

typedef _Shot = ({Uint8List rgba, int width, int height});

/// The whole view as it is drawn at pixel ratio 1; with a [name] also written as `build/polish-c/<name>.png`.
Future<_Shot> _shot(WidgetTester tester, {String? name}) async {
  await tester.pump();
  final view = tester.view;
  final size = view.physicalSize / view.devicePixelRatio;
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final shot = await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final raw = (await image.toByteData())!;
    if (name != null) {
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final file = File('$_folder/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(png);
    }
    return (rgba: raw.buffer.asUint8List(), width: image.width, height: image.height);
  });
  if (name != null) expect(File('$_folder/$name.png').lengthSync(), greaterThan(1000), reason: name);
  return shot!;
}

/// The red, green and blue of the pixel at [at], summed.
int _brightness(_Shot shot, Offset at) {
  final x = at.dx.round().clamp(0, shot.width - 1);
  final y = at.dy.round().clamp(0, shot.height - 1);
  final i = (y * shot.width + x) * 4;
  return shot.rgba[i] + shot.rgba[i + 1] + shot.rgba[i + 2];
}

RenderBox _mapBox(WidgetTester tester) => tester.renderObject<RenderBox>(find.byType(CityMapView));

/// Where the centre of [cell] lands on the screen: the map's own stage, then the map box's place on the view.
Offset _cellOnScreen(WidgetTester tester, CityCell cell) {
  final box = _mapBox(tester);
  return box.localToGlobal(CityStage.fit(box.size).centreOf(cell));
}

/// Whether the map's overlay layer carries a scrim.
bool _scrimDrawn(WidgetTester tester) => find
    .byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is CityOverlayPainter && (w.painter! as CityOverlayPainter).scrim != null,
    )
    .evaluate()
    .isNotEmpty;

/// Opens the guide for [players] and steps to card [card] (1 to 4, or the recap when [long] is false), lets that card
/// run [seconds], and returns the picture. The tree is taken down first so two renders can follow in one test.
Future<_Shot> _render(
  WidgetTester tester, {
  required int card,
  required bool spotlight,
  int players = 4,
  bool phone = false,
  bool long = true,
  Size size = const Size(1280, 800),
  int seconds = 5,
  String? name,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final pump = OpeningPump(players, phone: phone, long: long, spotlight: spotlight);
  await pump.open(tester, size: size);
  for (var i = 1; i < card; i++) {
    await pump.next(tester);
  }
  await tester.pump(Duration(seconds: seconds));
  return _shot(tester, name: name);
}

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  testWidgets('card 1: a lane tile is darker with the scrim, a Plaza tile is the same', (tester) async {
    final off = await _render(tester, card: 1, spotlight: false, seconds: 1);
    final lane = _cellOnScreen(tester, (gx: 4, gy: 3));
    final corner = _cellOnScreen(tester, (gx: 0, gy: 0));
    final plaza = _cellOnScreen(tester, (gx: 5, gy: 6));
    final on = await _render(tester, card: 1, spotlight: true, seconds: 1, name: 'guide-card-1');
    expect(openingLitCells(0, const []), isNot(contains((gx: 4, gy: 3))));
    expect(_brightness(on, lane), lessThan(_brightness(off, lane)), reason: 'the lane is not described: dimmed');
    expect(_brightness(on, plaza), _brightness(off, plaza), reason: 'the Plaza is described: lit');
    expect(_brightness(on, corner), _brightness(off, corner), reason: 'a corner district is described: lit');
  });

  testWidgets('card 2: a seated name tag is the same with and without the scrim', (tester) async {
    final off = await _render(tester, card: 2, spotlight: false);
    final box = _mapBox(tester);
    final stage = CityStage.fit(box.size);
    final scene = CityScene.from(tester.widget<CityMapView>(find.byType(CityMapView)).snapshot);
    final marks = tester.widget<CityMapView>(find.byType(CityMapView)).opening!;
    final tags = cityOpeningTags(stage, scene.tokens, marks, headRadius: cityTokenHeadUnits * stage.unit);
    expect(tags, isNotEmpty);
    final centres = [for (final tag in tags) box.localToGlobal(tag.rect.center)];
    final on = await _render(tester, card: 2, spotlight: true, name: 'guide-card-2');
    // At least one tag stands where the scrim dims the map, or the comparison proves nothing.
    final dimmed = OpeningScrimPainter(
      stage: stage,
      lit: openingLitCells(1, ['cog-hill', 'candy-harbour', 'pepper-park', 'lantern-ridge']),
    );
    expect(
      tags.any((tag) => dimmed.scrimPath.contains(tag.rect.center)) ||
          tags.any((tag) => dimmed.scrimPath.contains(tag.rect.topLeft)),
      isTrue,
      reason: 'a tag spills over a dimmed tile',
    );
    for (final centre in centres) {
      expect(_brightness(on, centre), _brightness(off, centre), reason: 'tag at $centre');
    }
  });

  testWidgets('card 3: a road tile is lit, a grass tile is dimmed', (tester) async {
    final off = await _render(tester, card: 3, spotlight: false);
    final road = _cellOnScreen(tester, (gx: 4, gy: 4));
    final plaza = _cellOnScreen(tester, (gx: 6, gy: 6));
    final grass = _cellOnScreen(tester, (gx: 6, gy: 1));
    final on = await _render(tester, card: 3, spotlight: true, name: 'guide-card-3');
    expect(openingLitCells(2, const []), contains((gx: 4, gy: 4)));
    expect(openingLitCells(2, const []), isNot(contains((gx: 6, gy: 1))));
    expect(_brightness(on, road), _brightness(off, road), reason: 'a road is described: lit');
    expect(_brightness(on, plaza), _brightness(off, plaza), reason: 'the Plaza is described: lit');
    expect(_brightness(on, grass), lessThan(_brightness(off, grass)), reason: 'grass is not described: dimmed');
  });

  // The back house of cog-hill: its roof centre, 0.3 tile (0.5 * 0.6) above the ground, as the map draws it.
  Offset backHouseRoof(WidgetTester tester) {
    final box = _mapBox(tester);
    final block = cityDistrictBlocks['cog-hill']!;
    return box.localToGlobal(CityStage.fit(box.size).project(block.gx + 0.5, block.gy + 0.5, 0.3));
  }

  /// Whether [at] (on screen) is inside a flat ground diamond of [lit].
  bool groundLit(WidgetTester tester, Set<CityCell> lit, Offset at) {
    final box = _mapBox(tester);
    final stage = CityStage.fit(box.size);
    final holes = Path();
    for (final cell in lit) {
      holes.addPolygon(stage.diamond(cell), true);
    }
    return holes.contains(box.globalToLocal(at));
  }

  testWidgets('card 1: a lit district house roof, above its ground diamond, stays bright', (tester) async {
    final off = await _render(tester, card: 1, spotlight: false, seconds: 1);
    final roof = backHouseRoof(tester);
    expect(groundLit(tester, openingLitCells(0, const []), roof), isFalse, reason: 'the roof is above the diamond');
    final on = await _render(tester, card: 1, spotlight: true, seconds: 1);
    expect(_brightness(on, roof), _brightness(off, roof), reason: 'a lit district house is described: bright');
  });

  testWidgets('card 1: above the shortest house of a lit district the map is dimmed', (tester) async {
    final off = await _render(tester, card: 1, spotlight: false, seconds: 1);
    // The shortest house of candy-harbour stands on the block's second tile along the top row: 0.38 * 0.6 = 0.228 tile
    // tall. The point is 0.34 tile up over that tile's back corner: above the house and above its left neighbour's
    // 0.3 roof, yet under the old cut of 0.372.
    final box = _mapBox(tester);
    final block = cityDistrictBlocks['candy-harbour']!;
    final above = box.localToGlobal(CityStage.fit(box.size).project(block.gx + 1.0, block.gy.toDouble(), 0.34));
    final on = await _render(tester, card: 1, spotlight: true, seconds: 1);
    expect(_brightness(on, above), lessThan(_brightness(off, above)), reason: 'above a short roof: not described');
  });

  testWidgets('card 2: a seated players house roof stays bright', (tester) async {
    final off = await _render(tester, card: 2, spotlight: false);
    final roof = backHouseRoof(tester);
    final seated = openingLitCells(1, ['cog-hill', 'candy-harbour', 'pepper-park', 'lantern-ridge']);
    expect(groundLit(tester, seated, roof), isFalse, reason: 'the roof is above the diamond');
    final on = await _render(tester, card: 2, spotlight: true);
    expect(_brightness(on, roof), _brightness(off, roof), reason: 'a seated district house is described: bright');
  });

  testWidgets('card 3: a district house roof is dimmed, the districts are not described', (tester) async {
    final off = await _render(tester, card: 3, spotlight: false);
    final roof = backHouseRoof(tester);
    final on = await _render(tester, card: 3, spotlight: true);
    expect(_brightness(on, roof), lessThan(_brightness(off, roof)), reason: 'an unlit house is dimmed');
  });

  testWidgets('card 4 draws no map and no scrim; the recap draws the map with no scrim', (tester) async {
    await _render(tester, card: 4, spotlight: true, name: 'guide-card-4');
    expect(find.byType(CityMapView), findsNothing);
    expect(_scrimDrawn(tester), isFalse);
    await _render(tester, card: 1, spotlight: true, long: false, name: 'guide-recap');
    expect(find.byType(CityMapView), findsOneWidget);
    expect(_scrimDrawn(tester), isFalse);
  });

  testWidgets('card 1 on a phone host at 844x390 is pictured with the scrim', (tester) async {
    await _render(
      tester,
      card: 1,
      spotlight: true,
      phone: true,
      size: const Size(844, 390),
      name: 'guide-card-1-phone',
    );
    expect(_scrimDrawn(tester), isTrue);
  });
}
