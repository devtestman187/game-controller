import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// The screen the marks are drawn on: a quarter of the TV room, so the stage is 0.5 screen pixels per
/// design unit and the whole stage fills the screen.
const _renderWidth = 960;
const _renderHeight = 540;
const _renderSize = ui.Size(960, 540);

/// The device pixel ratio the marks are drawn at: the TV frame, where a design unit is one physical pixel.
const _pixelRatio = 2.0;

/// How far either side of a name pill's centre the search for its fill reaches, in screen pixels: wide
/// enough for any one pill, and clear of every other.
const _boxHalfPx = 60;

/// How many fill-coloured pixels a name pill must show in that box. A pill of 26 units is about 75 by
/// 25 pixels, and its text covers about 40 per cent of it.
const _minPillPixels = 100;

/// A pixel is the fill when every channel is within this much of it: the look's shading and the
/// outline's antialiasing move the colour a little.
const _colourTolerance = 24;

/// The Bolts strip's band on the stage, in design units: y 930 to 1040.
const _bandTopUnits = 930.0;
const _bandBottomUnits = 1040.0;

/// A row two design units tall near the strip's top, 5 units below it. There a card is only its pill:
/// the character's head, its accessories and the Bolt all sit lower, so only the card's own edges
/// show there.
const _edgeRowTopUnits = 935.0;
const _edgeRowBottomUnits = 937.0;

/// The stage's centre column on the screen, where the strip must centre its cards.
const _centreColumn = 480;

/// How far the leftmost and rightmost card columns may stray from [_centreColumn] and still count as
/// centred, in screen pixels.
const _centreToleranceColumns = 2;

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
final _stage = CityStage.fit(_renderSize);
final _backdropPx = argb(CityPalette.backdrop);
final _plazaPx = argb(CityPalette.paper);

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

/// The screen position of the stage point ([x], [y]) in design units.
ui.Offset _at(double x, double y) => _stage.origin + ui.Offset(x, y) * _stage.unit;

/// The fill of the district at [cornerId] on its pill: its colour plus 30 per cent white.
int _districtPx(String cornerId) => argb(cityLighten(CityPalette.districtColour(cornerId), 0.3));

/// How many pixels in the box around [centre] are [colour] within [_colourTolerance].
int _countNear(Pixels pixels, ui.Offset centre, int colour) {
  var count = 0;
  for (var y = (centre.dy - _boxHalfPx).round(); y < (centre.dy + _boxHalfPx).round(); y++) {
    for (var x = (centre.dx - _boxHalfPx).round(); x < (centre.dx + _boxHalfPx).round(); x++) {
      final onScreen = x >= 0 && y >= 0 && x < _renderWidth && y < _renderHeight;
      if (onScreen && colourGap(pixels.at(x, y), colour) <= _colourTolerance) {
        count++;
      }
    }
  }
  return count;
}

/// The screen columns that hold any pixel between stage rows [topUnits] and [bottomUnits] that is not
/// the backdrop, in order.
List<int> _inkColumns(Pixels pixels, double topUnits, double bottomUnits) {
  final top = _at(0, topUnits).dy.round();
  final bottom = _at(0, bottomUnits).dy.round();
  return [
    for (var x = 0; x < _renderWidth; x++)
      if ([for (var y = top; y < bottom; y++) pixels.at(x, y)].any((px) => px != _backdropPx)) x,
  ];
}

/// [count] players' cards, in seat order, with Bolts that rise with the seat.
List<CityStripCard> _cards(int count) => [
  for (var seat = 0; seat < count; seat++)
    CityStripCard(playerId: 'player-$seat', seat: seat, bolts: seat * 10, absent: false),
];

void main() {
  testWidgets('the TV frame shows the four district names and the Plaza name', (tester) async {
    final pixels = await _render(
      tester,
      (canvas) => paintCityNames(canvas, _stage, _look, phone: false, pixelRatio: _pixelRatio),
    );

    expect(_countNear(pixels, _at(960, 66), _districtPx('cog-hill')), greaterThan(_minPillPixels));
    expect(_countNear(pixels, _at(1665, 410), _districtPx('candy-harbour')), greaterThan(_minPillPixels));
    expect(_countNear(pixels, _at(255, 410), _districtPx('lantern-ridge')), greaterThan(_minPillPixels));
    expect(_countNear(pixels, _at(1235, 880), _districtPx('pepper-park')), greaterThan(_minPillPixels));
    expect(_countNear(pixels, _at(960, 572), _plazaPx), greaterThan(_minPillPixels));
  });

  testWidgets('the phone frame shows only the Plaza name', (tester) async {
    final pixels = await _render(
      tester,
      (canvas) => paintCityNames(canvas, _stage, _look, phone: true, pixelRatio: _pixelRatio),
    );

    expect(_countNear(pixels, _at(960, 572), _plazaPx), greaterThan(_minPillPixels));
    expect(_countNear(pixels, _at(960, 66), _districtPx('cog-hill')), 0);
    expect(_countNear(pixels, _at(1665, 410), _districtPx('candy-harbour')), 0);
    expect(_countNear(pixels, _at(255, 410), _districtPx('lantern-ridge')), 0);
    expect(_countNear(pixels, _at(1235, 880), _districtPx('pepper-park')), 0);
  });

  for (final count in [4, 8]) {
    testWidgets('$count cards are centred on the stage', (tester) async {
      final pixels = await _render(
        tester,
        (canvas) => paintCityStrip(canvas, _stage, _look, _cards(count), phone: false, pixelRatio: _pixelRatio),
      );

      final columns = _inkColumns(pixels, _edgeRowTopUnits, _edgeRowBottomUnits);
      final centre = (columns.first + columns.last + 1) / 2;
      expect(centre, closeTo(_centreColumn, _centreToleranceColumns));
    });
  }

  testWidgets('an empty strip draws nothing in its band', (tester) async {
    final pixels = await _render(
      tester,
      (canvas) => paintCityStrip(canvas, _stage, _look, const [], phone: false, pixelRatio: _pixelRatio),
    );

    expect(_inkColumns(pixels, _bandTopUnits, _bandBottomUnits), isEmpty);
  });
}
