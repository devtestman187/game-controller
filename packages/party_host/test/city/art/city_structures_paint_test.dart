import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/structures.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// The map paints the winner structures (polish B2b): a structure's tile differs from the same map without it.

const _size = Size(960, 540);
final _boundaryKey = GlobalKey();

/// The two structures: a kiosk and a hexagon building on free ground tiles (from [structureCell], on two roads).
List<CityStructure> _structures() => [
  CityStructure(
    ownerId: 'p1',
    kind: StructureKind.trophyKiosk,
    cell: structureCell(roadId: 'cog-hill', built: 3, taken: {})!,
    round: 1,
  ),
  CityStructure(
    ownerId: 'p2',
    kind: StructureKind.shapeHexagon,
    cell: structureCell(roadId: 'pepper-park', built: 3, taken: {})!,
    round: 2,
  ),
];

CitySnapshot _snapshot({required bool withStructures}) {
  final demo = cityDemoSnapshot();
  return CitySnapshot(
    board: demo.board,
    rules: demo.rules,
    tilesBuilt: demo.tilesBuilt,
    tokens: demo.tokens,
    bolts: demo.bolts,
    hasRoadworks: demo.hasRoadworks,
    structures: withStructures ? _structures() : const [],
  );
}

Future<void> _pump(WidgetTester tester, CitySnapshot snapshot) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: _size,
          child: CityMapView(snapshot: snapshot, colorOf: (id) => id == 'p1' ? const Color(0xFFE02020) : null),
        ),
      ),
    ),
  );
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, _size, () {});
  await tester.pump();
}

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

void main() {
  testWidgets('a kiosk and a hexagon building change the pixels at their own tile centres', (tester) async {
    final layout = CityLayout.compute(
      size: _size,
      board: _snapshot(withStructures: false).board,
      rules: _snapshot(withStructures: false).rules,
    );
    await _pump(tester, _snapshot(withStructures: false));
    final bare = await _pixels(tester);
    await _pump(tester, _snapshot(withStructures: true));
    final built = await _pixels(tester);
    for (final structure in _structures()) {
      final spot = layout.stage.centreOf(structure.cell);
      expect(_at(built, spot), isNot(_at(bare, spot)), reason: '${structure.kind} at ${structure.cell}');
    }
  });

  testWidgets('the kiosk takes the winner color the map was given', (tester) async {
    final layout = CityLayout.compute(
      size: _size,
      board: _snapshot(withStructures: false).board,
      rules: _snapshot(withStructures: false).rules,
    );
    await _pump(tester, _snapshot(withStructures: true));
    final built = await _pixels(tester);
    // The body's left and right faces are the winner's red darkened, so red stays the strongest channel there.
    final kiosk = _structures().first;
    final base = layout.stage.centreOf(kiosk.cell);
    final c = _at(built, base + Offset(0, -layout.tileSize * 0.05));
    expect(c.r, greaterThan(c.g + 40), reason: '$c');
    expect(c.r, greaterThan(c.b + 40), reason: '$c');
  });
}
