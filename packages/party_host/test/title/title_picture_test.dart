import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show TitleScene, TitleStage;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/title/title_clock.dart';
import 'package:party_host/src/title/title_scene.dart' show titleDriftShare, titleMapZoom;

import '../city/art/city_art_support.dart';
import '../support/all_looks.dart';
import '../support/toy_fonts.dart';

/// Pictures of the title scene for a human to look at (startseq slice 2), 1920x1080, written to build/startseq/ in the
/// worktree. They are checked only for decoding and not being one flat color.

final _origin = DateTime(2026, 12, 8, 12);
const _size = Size(1920, 1080);
final _boundaryKey = GlobalKey();

Future<void> _shoot(
  WidgetTester tester,
  String name, {
  required bool night,
  required TitleStage stage,
  required double seconds,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: _size,
    clock: () => DateTime(2026, 12, 8, night ? 23 : 12),
    screen: RepaintBoundary(
      key: _boundaryKey,
      child: TitleScene(stage: stage),
    ),
    stillSky: false,
    overrides: [
      // The harness runs 0.5 s of frames after it mounts; the scene is at t = 0 after that.
      titleClockProvider.overrideWithValue(() => _origin.subtract(const Duration(milliseconds: 500))),
      titleClockOriginProvider.overrideWithValue(_origin),
    ],
  );
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, tester.getSize(find.byType(CityMapView)), () {});
  await tester.pump(Duration(milliseconds: (seconds * 1000).round()));
  final png = (await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
    final image = await boundary.toImage();
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  }))!;
  await tester.runAsync(() async {
    final directory = Directory('../../build/startseq')..createSync(recursive: true);
    await File('${directory.path}/$name').writeAsBytes(png);
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final rgba = (await image.toByteData())!.buffer.asUint32List();
    expect(image.width, 1920, reason: name);
    expect(rgba.toSet().length, greaterThan(1), reason: '$name is blank');
  });
}

/// The four corner districts (their 2x2 blocks) must stay inside the frame at every drift extreme. This uses the same
/// camera and stage math as TitleScene's map: the zoom and the drift share are the scene's own constants.
void _expectDistrictsInFrame() {
  const frame = Size(1920, 1080);
  final camera = CityCamera(
    tileWidth: titleMapZoom * cityTileUnits,
    focus: const Offset(cityStageWidth / 2, cityStageHeight / 2),
    at: frame.center(Offset.zero),
  );
  final stage = CityStage.fit(frame, camera: camera);
  final inFrame = ui.Rect.fromLTWH(0, 0, frame.width, frame.height);
  for (final sx in [-1.0, 1.0]) {
    for (final sy in [-1.0, 1.0]) {
      final drift = Offset(sx * titleDriftShare * frame.width, sy * titleDriftShare * frame.height);
      for (final block in cityDistrictBlocks.entries) {
        final centre = stage.project(block.value.gx + 1.0, block.value.gy + 1.0) + drift;
        expect(inFrame.contains(centre), isTrue, reason: '${block.key} centre $centre at drift $drift');
      }
    }
  }
}

void main() {
  setUpAll(loadLookFonts);

  test('the four corner districts stay in the frame at the drift extremes', _expectDistrictsInFrame);

  testWidgets('t1-t0.png', (tester) => _shoot(tester, 't1-t0.png', night: false, stage: TitleStage.intro, seconds: 0));
  testWidgets('t1-t3.png', (tester) => _shoot(tester, 't1-t3.png', night: false, stage: TitleStage.intro, seconds: 3));
  testWidgets(
    't2-mid.png',
    (tester) => _shoot(tester, 't2-mid.png', night: true, stage: TitleStage.intro, seconds: 0.5),
  );
  testWidgets('t2-lit.png', (tester) => _shoot(tester, 't2-lit.png', night: true, stage: TitleStage.intro, seconds: 3));
  testWidgets(
    't1-home.png',
    (tester) => _shoot(tester, 't1-home.png', night: false, stage: TitleStage.home, seconds: 3),
  );
  testWidgets(
    't2-home.png',
    (tester) => _shoot(tester, 't2-home.png', night: true, stage: TitleStage.home, seconds: 3),
  );
  // The drift's extremes (x at a quarter of its 60 s loop, y at 2.6 s): the corners must still be map.
  testWidgets(
    't1-drift-x.png',
    (tester) => _shoot(tester, 't1-drift-x.png', night: false, stage: TitleStage.intro, seconds: 15),
  );
  testWidgets(
    't1-drift-y.png',
    (tester) => _shoot(tester, 't1-drift-y.png', night: false, stage: TitleStage.intro, seconds: 2.6),
  );
  testWidgets(
    't1-drift-xneg.png',
    (tester) => _shoot(tester, 't1-drift-xneg.png', night: false, stage: TitleStage.intro, seconds: 45),
  );
}
