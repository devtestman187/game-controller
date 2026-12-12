import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// The screen the tiles are drawn on in these tests: a quarter of the TV room, so the stage is
/// 0.5 screen pixels per design unit and a tile's diamond is 60 pixels wide.
const _renderWidth = 960;
const _renderHeight = 540;
const _renderSize = ui.Size(960, 540);

/// The tile every single-tile test draws, and a Plaza cell with no fountain on it.
const _testCell = (gx: 2, gy: 2);

/// The Plaza's block, 5 to 7 on each axis, and its middle tile where the fountain stands.
final _plazaCells = [
  for (var gx = 5; gx <= 7; gx++)
    for (var gy = 5; gy <= 7; gy++) (gx: gx, gy: gy),
];

/// How far above a tile's centre a probe sits: 4 pixels (8 design units at 0.5 pixels per unit), inside
/// the top diamond, which is only 15 pixels from centre to corner, and clear of the stud and the centre line.
const _probeAboveCentrePx = 4.0;

/// The fountain's pillar is 36 design units tall, which is 18 pixels at 0.5 pixels per unit: the
/// star sits on top of it.
const _starAboveFountainPx = 18.0;

/// How far above a tile's top corner a probe sits, in pixels: clear of the diamond, which ends at the corner.
const _probeAboveTopCornerPx = 8.0;

/// The side face probe sits 2 pixels below the bottom corner and 2 pixels left of it: inside the left face,
/// whose depth is 8.4 design units, 4.2 pixels at 0.5 pixels per unit, and clear of the face's outline.
const _faceDepthInsetPx = 2.0;
const _faceEdgeInsetPx = 2.0;

/// The left face is the top darkened toward black by this share, as the slab paints it.
const _leftFaceDarkenShare = 0.30;

/// A pixel is dark when it is darker than this luminance: the tray reads dark.
const _darkLuminance = 0.3;

/// How far a channel may stray from its colour and still count as that colour: the look's shader
/// shades a body, so its colour is not exact.
const _colourTolerance = 24;

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
final _stage = CityStage.fit(_renderSize);

/// Draws [paint] on a backdrop-filled screen of [_renderSize] and reads back its pixels.
Future<Pixels> _render(WidgetTester tester, void Function(ui.Canvas canvas) paint) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _renderSize);
    canvas.drawRect(ui.Offset.zero & _renderSize, ui.Paint()..color = CityPalette.backdrop);
    paint(canvas);
    final image = await recorder.endRecording().toImage(_renderWidth, _renderHeight);
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, _renderWidth);
}

/// The pixel [_probeAboveCentrePx] above [cell]'s centre, 0xRRGGBB.
int _aboveCentre(Pixels pixels, CityCell cell) {
  final probe = _stage.centreOf(cell) - const ui.Offset(0, _probeAboveCentrePx);
  return pixels.at(probe.dx.round(), probe.dy.round());
}

/// The pixel at [cell]'s exact centre, 0xRRGGBB.
int _atCentre(Pixels pixels, CityCell cell) {
  final centre = _stage.centreOf(cell);
  return pixels.at(centre.dx.round(), centre.dy.round());
}

double _luminance(int colour) => ui.Color(0xFF000000 | colour).computeLuminance();

void main() {
  testWidgets('a built tile is cream just above its centre', (tester) async {
    final pixels = await _render(tester, (canvas) {
      paintCityTile(canvas, _stage, _testCell, _look, built: true);
    });
    expect(colourGap(_aboveCentre(pixels, _testCell), argb(CityPalette.cream)), lessThanOrEqualTo(_colourTolerance));
  });

  testWidgets('an unbuilt tile is dark just above its centre', (tester) async {
    final pixels = await _render(tester, (canvas) {
      paintCityTile(canvas, _stage, _testCell, _look, built: false);
    });
    expect(_luminance(_aboveCentre(pixels, _testCell)), lessThan(_darkLuminance));
  });

  testWidgets('a stud paints its colour at the tile centre', (tester) async {
    final stud = cityPlayerColour(0);
    final pixels = await _render(tester, (canvas) {
      paintCityTile(canvas, _stage, _testCell, _look, built: true, stud: stud);
    });
    expect(colourGap(_atCentre(pixels, _testCell), argb(stud)), lessThanOrEqualTo(_colourTolerance));
  });

  testWidgets('built and unbuilt tiles paint different pixels, so a state change shows', (tester) async {
    final built = await _render(tester, (canvas) {
      paintCityTile(canvas, _stage, _testCell, _look, built: true);
    });
    final unbuilt = await _render(tester, (canvas) {
      paintCityTile(canvas, _stage, _testCell, _look, built: false);
    });
    expect(_aboveCentre(built, _testCell), isNot(_aboveCentre(unbuilt, _testCell)));
  });

  testWidgets('every Plaza cell but the fountain one is a mosaic colour above its centre, not plain cream', (
    tester,
  ) async {
    // Map redesign 2b: the eight tiles round the fountain are a slot-colour mosaic (city_plaza_mosaic_test.dart).
    final pixels = await _render(tester, (canvas) => paintCityPlaza(canvas, _stage, _look));
    for (final cell in _plazaCells.where((cell) => cell != cityPlazaFountainCell)) {
      expect(
        colourGap(_aboveCentre(pixels, cell), argb(CityPalette.cream)),
        greaterThan(_colourTolerance),
        reason: 'cell $cell',
      );
    }
  });

  testWidgets('the fountain star is gold where it sits on the pillar, not cream', (tester) async {
    final pixels = await _render(tester, (canvas) => paintCityPlaza(canvas, _stage, _look));
    final centre = _stage.centreOf(cityPlazaFountainCell);
    final star = pixels.at(centre.dx.round(), (centre.dy - _starAboveFountainPx).round());
    expect(colourGap(star, argb(CityPalette.gold)), lessThanOrEqualTo(_colourTolerance));
    expect(colourGap(star, argb(CityPalette.cream)), greaterThan(_colourTolerance));
  });

  testWidgets('the slab side face hangs below the top diamond bottom corner', (tester) async {
    final pixels = await _render(tester, (canvas) {
      paintCityTile(canvas, _stage, _testCell, _look, built: true);
    });
    final bottom = _stage.diamond(_testCell)[2];
    final probe = bottom + const ui.Offset(-_faceEdgeInsetPx, _faceDepthInsetPx);
    final face = cityDarken(CityPalette.cream, _leftFaceDarkenShare);
    expect(
      colourGap(pixels.at(probe.dx.round(), probe.dy.round()), argb(face)),
      lessThanOrEqualTo(_colourTolerance),
      reason: 'probe at $probe',
    );
  });

  testWidgets('the slab casts nothing above the top diamond top corner', (tester) async {
    final pixels = await _render(tester, (canvas) {
      paintCityTile(canvas, _stage, _testCell, _look, built: true);
    });
    final top = _stage.diamond(_testCell)[0];
    final probe = top - const ui.Offset(0, _probeAboveTopCornerPx);
    expect(pixels.at(probe.dx.round(), probe.dy.round()), argb(CityPalette.backdrop));
  });
}
