import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import '../../support/toy_fonts.dart';
import 'city_art_support.dart';
import 'city_render_fixture.dart';

/// The environment variable that names the folder the PNGs go to, and the folder used without it.
const _renderDirVariable = 'MAP3_RENDER_DIR';
const _defaultRenderDir = 'E:/AI/m17-scoping/map3-renders';

/// One screen the map is drawn on: its name for the file, its logical size and its pixel ratio.
typedef _Frame = ({String name, Size size, double ratio});

/// The three frames of the map: the TV, the tablet and the phone host, each at its own scale.
const _frames = <_Frame>[
  (name: 'tv', size: Size(960, 540), ratio: 2.0),
  (name: 'tablet', size: Size(960, 600), ratio: 1.333),
  (name: 'phone', size: Size(1200, 540), ratio: 0.667),
];

const _playerCounts = [2, 4, 6, 8];

final _boundaryKey = GlobalKey();

/// The folder the PNGs are written to, made when missing, or null when it cannot be made.
Directory? _renderDir() {
  final directory = Directory(Platform.environment[_renderDirVariable] ?? _defaultRenderDir);
  try {
    directory.createSync(recursive: true);
    return directory;
  } on FileSystemException {
    // The folder is a convenience for the owner; without it the test still renders and checks.
    return null;
  }
}

/// Draws [snapshot] in the full view under the TV look on [frame] and returns the PNG of the screen.
Future<Uint8List> _renderPng(WidgetTester tester, _Frame frame, CitySnapshot snapshot) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: frame.size,
    screen: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: frame.size,
          child: CityMapView(snapshot: snapshot),
        ),
      ),
    ),
  );
  tester.view.physicalSize = frame.size * frame.ratio;
  tester.view.devicePixelRatio = frame.ratio;
  // The view reads its device ratio once while it builds, so it is told to build again at the new one.
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, frame.size, () {}, pixelRatio: frame.ratio);
  await tester.pump();
  expect(tester.takeException(), isNull);

  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: frame.ratio);
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  });
  return bytes!;
}

/// Writes [png] to [name] in [directory] when there is one, then checks it decodes and is not one flat colour.
Future<void> _writeAndCheck(WidgetTester tester, Directory? directory, String name, Uint8List png) async {
  await tester.runAsync(() async {
    if (directory != null) await File('${directory.path}/$name').writeAsBytes(png);
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final rgba = (await image.toByteData())!.buffer.asUint32List();
    expect(image.width, greaterThan(0), reason: name);
    expect(rgba.toSet().length, greaterThan(1), reason: '$name is blank');
  });
}

/// The label the map's painters draw for the middle of the board, and the size the width case sets it at.
const _plazaName = 'Center Plaza';
const _plazaFontPx = 20.0;

void main() {
  final directory = _renderDir();

  setUpAll(loadLookFonts);

  testWidgets('a painter label is laid out in the app font, not the test engine box font', (tester) async {
    final painter = TextPainter(
      text: TextSpan(
        text: _plazaName,
        style: ToyType.frame.body.copyWith(fontSize: _plazaFontPx, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final boxWidth = _plazaName.length * _plazaFontPx;
    expect(painter.width, isNot(closeTo(boxWidth, 1)), reason: 'width ${painter.width}, box font $boxWidth');
    painter.dispose();
  });

  for (final frame in _frames) {
    group('the map renders on the ${frame.name} frame', () {
      testWidgets('2, 4, 6 and 8 players decode to a PNG that is not blank', (tester) async {
        for (final players in _playerCounts) {
          final png = await _renderPng(tester, frame, snapshotFor(players));
          await _writeAndCheck(tester, directory, '${frame.name}-${players}p.png', png);
        }
      });

      testWidgets(
        'the gate shots, with the gate road token one tile before the gate, decode to a PNG that is not blank',
        (tester) async {
          for (final shot in gateShots) {
            final png = await _renderPng(tester, frame, gateSnapshot(shot));
            await _writeAndCheck(tester, directory, 'gate-${shot.name}-${frame.name}.png', png);
          }
        },
      );

      testWidgets('the gate on tile 0 of a corner road and of a lane, token on tile 0, decodes to a PNG', (
        tester,
      ) async {
        for (final shot in gateTile0Shots) {
          final png = await _renderPng(tester, frame, gateSnapshot(shot));
          await _writeAndCheck(tester, directory, 'gate-${shot.name}-${frame.name}.png', png);
        }
      });

      testWidgets(
        'the centre-line gate at (4,4) with the token on (4,3) and the lane token on (4,2) decodes to a PNG',
        (tester) async {
          final png = await _renderPng(tester, frame, centreGateSnapshot());
          await _writeAndCheck(tester, directory, 'gate-centre-${frame.name}.png', png);
        },
      );
    });
  }
}
