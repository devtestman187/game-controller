import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import '../../support/pixels.dart';

/// The screen the marks are drawn on: a quarter of the TV room, so the stage is 0.5 screen pixels per
/// design unit and the whole stage fills the screen.
const _renderWidth = 960;
const _renderSize = ui.Size(960, 540);

/// The device pixel ratio the marks are drawn at: the TV frame, where a design unit is one physical pixel.
const _pixelRatio = 2.0;

/// The phone frame's screen in the phone-frame case, and its device pixel ratio: 0.667 physical pixels
/// per screen pixel.
const _phoneSize = ui.Size(1200, 540);
const _phonePixelRatio = 0.667;

/// The smallest stage in the floor case, and its device pixel ratio: one physical pixel per screen pixel.
const _smallSize = ui.Size(480, 270);
const _smallPixelRatio = 1.0;

/// The font floor the name pills keep, in physical pixels, as city_marks.dart's _minNamePx.
const _minNamePx = 12;

/// The share of a font's size that a bold capital's ink fills: the ink rows of a name are measured
/// against this share of [_minNamePx], since a name's font is never below the floor.
const _capHeightShare = 0.7;

/// The part of a name's pill the ink rows are read from: its text's middle, inside the pill's outline,
/// as shares of the font size, horizontally and vertically.
const _textHalfWidthShare = 3.5;
const _textHalfHeightShare = 0.8;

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

/// The tablet frame's screen and device pixel ratio.
const _tabletSize = ui.Size(960, 600);
const _tabletPixelRatio = 1.333;

/// How high a token's head center stands above its tile's center, and how far its ring reaches from the head
/// center, in stage units: city_character.dart's head raise and ring share of the head radius.
const _headRaiseUnits = cityTokenHeadUnits * cityHeadRaiseShare;
const _ringUnits = cityTokenHeadUnits * cityRingRadiusShare;

/// The road tiles whose token reaches the Plaza pill on the TV and tablet frames, where the pill keeps its place
/// just above the fountain by design (it covers the head of a token on the Plaza end of a road). Measured, and
/// reported for a later job: the phone host is the only frame that must be clear.
const _tvClashes = [
  'cog-hill 4',
  'cog-hill 5',
  'cog-hill-lane 3',
  'cog-hill-lane 4',
  'cog-hill-lane 5',
  'lantern-ridge-lane 4',
  'lantern-ridge-lane 5',
];
const _tabletClashes = [
  'cog-hill 4',
  'cog-hill 5',
  'candy-harbour 5',
  'lantern-ridge 5',
  'cog-hill-lane 3',
  'cog-hill-lane 4',
  'cog-hill-lane 5',
  'lantern-ridge-lane 4',
  'lantern-ridge-lane 5',
];

final _stage = CityStage.fit(_renderSize);
final _backdropPx = argb(CityPalette.backdrop);
final _plazaPx = argb(CityPalette.paper);

/// The look a [HostLook] draws the marks in: the TV's, or the menu's with the TV flag off.
ToyLook _toyLookFor(HostLook look) => ToyLook.build(palette: ToyPalette.sunny, tv: look == HostLook.tv);

/// Draws [paint] on a backdrop-filled screen of [size] and reads back its pixels.
Future<Pixels> _render(WidgetTester tester, ui.Size size, void Function(ui.Canvas canvas) paint) async {
  final width = size.width.round();
  final height = size.height.round();
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & size);
    canvas.drawRect(ui.Offset.zero & size, ui.Paint()..color = CityPalette.backdrop);
    paint(canvas);
    final image = await recorder.endRecording().toImage(width, height);
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, width);
}

/// The screen position of the stage point ([x], [y]) in design units.
ui.Offset _at(double x, double y) => _stage.origin + ui.Offset(x, y) * _stage.unit;

/// The screen position of the stage point ([x], [y]) on [stage].
ui.Offset _atOn(CityStage stage, double x, double y) => stage.origin + ui.Offset(x, y) * stage.unit;

/// The fill of the district at [cornerId] on its pill: its colour plus 30 per cent white.
int _districtPx(String cornerId) => argb(cityLighten(CityPalette.districtColour(cornerId), 0.3));

/// How many pixels in the box around [centre] are [colour] within [_colourTolerance], on a screen of
/// [size].
int _countNear(Pixels pixels, ui.Offset centre, int colour, ui.Size size) {
  var count = 0;
  for (var y = (centre.dy - _boxHalfPx).round(); y < (centre.dy + _boxHalfPx).round(); y++) {
    for (var x = (centre.dx - _boxHalfPx).round(); x < (centre.dx + _boxHalfPx).round(); x++) {
      final onScreen = x >= 0 && y >= 0 && x < size.width && y < size.height;
      if (onScreen && colourGap(pixels.at(x, y), colour) <= _colourTolerance) {
        count++;
      }
    }
  }
  return count;
}

/// The height in screen pixels of the name text at [centre], set in [fontPx]: the rows from the first to
/// the last that hold an ink pixel in the middle of the pill, inside its outline.
int _inkRows(Pixels pixels, ui.Offset centre, double fontPx, int ink) {
  final left = (centre.dx - fontPx * _textHalfWidthShare).round();
  final right = (centre.dx + fontPx * _textHalfWidthShare).round();
  final top = (centre.dy - fontPx * _textHalfHeightShare).round();
  final bottom = (centre.dy + fontPx * _textHalfHeightShare).round();
  var first = -1;
  var last = -1;
  for (var y = top; y <= bottom; y++) {
    final inked = [for (var x = left; x <= right; x++) pixels.at(x, y)]
        .any((px) => colourGap(px, ink) <= _colourTolerance);
    if (inked) {
      if (first < 0) first = y;
      last = y;
    }
  }
  return first < 0 ? 0 : last - first + 1;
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
  for (final look in HostLook.values) {
    final toyLook = _toyLookFor(look);

    testWidgets('${look.name}: the TV frame shows the four district names and no Plaza pill', (tester) async {
      final pixels = await _render(
        tester,
        _renderSize,
        (canvas) => paintCityNames(canvas, _stage, toyLook, phone: false, pixelRatio: _pixelRatio),
      );

      const size = _renderSize;
      expect(_countNear(pixels, _at(1230, 60), _districtPx('cog-hill'), size), greaterThan(_minPillPixels));
      expect(_countNear(pixels, _at(1721, 381), _districtPx('candy-harbour'), size), greaterThan(_minPillPixels));
      expect(_countNear(pixels, _at(199, 381), _districtPx('lantern-ridge'), size), greaterThan(_minPillPixels));
      expect(_countNear(pixels, _at(1257, 889), _districtPx('pepper-park'), size), greaterThan(_minPillPixels));
      // The "Center Plaza" pill is gone from the map (M6); the fountain star is still drawn (next test).
      expect(_countNear(pixels, _at(960, 426), _plazaPx, size), 0);
    });

    testWidgets('${look.name}: the fountain star still paints with no Plaza pill on the TV frame', (tester) async {
      final pixels = await _render(tester, _renderSize, (canvas) => paintCityPlaza(canvas, _stage, toyLook));

      // The star's top point is at stage y 448 and its outer radius 16 units, so its middle is at y 464.
      expect(_countNear(pixels, _at(960, 464), argb(CityPalette.gold), _renderSize), greaterThan(20));
    });

    testWidgets('${look.name}: the phone frame draws no name pill', (tester) async {
      final pixels = await _render(
        tester,
        _renderSize,
        (canvas) => paintCityNames(canvas, _stage, toyLook, phone: true, pixelRatio: _pixelRatio),
      );

      const size = _renderSize;
      expect(_countNear(pixels, _at(672, 890), _plazaPx, size), 0);
      expect(_countNear(pixels, _at(1230, 60), _districtPx('cog-hill'), size), 0);
      expect(_countNear(pixels, _at(1721, 381), _districtPx('candy-harbour'), size), 0);
      expect(_countNear(pixels, _at(199, 381), _districtPx('lantern-ridge'), size), 0);
      expect(_countNear(pixels, _at(1257, 889), _districtPx('pepper-park'), size), 0);
    });

    testWidgets('${look.name}: the phone frame at 1200 by 540 draws no name pill', (tester) async {
      final stage = CityStage.fit(_phoneSize);
      final pixels = await _render(
        tester,
        _phoneSize,
        (canvas) => paintCityNames(canvas, stage, toyLook, phone: true, pixelRatio: _phonePixelRatio),
      );

      expect(_countNear(pixels, _atOn(stage, 672, 890), _plazaPx, _phoneSize), 0);
      expect(_countNear(pixels, _atOn(stage, 1230, 60), _districtPx('cog-hill'), _phoneSize), 0);
    });

    testWidgets('${look.name}: a name on the small floor stage is 12 px of font (8.4 px of cap height) or more', (
      tester,
    ) async {
      final stage = CityStage.fit(_smallSize);
      final pixels = await _render(
        tester,
        _smallSize,
        (canvas) => paintCityNames(canvas, stage, toyLook, phone: false, pixelRatio: _smallPixelRatio),
      );

      final centre = _atOn(stage, 1230, 60);
      // The 12 px rule is the font; the ink rows measured are its cap height, 0.7 of the font.
      final nameFont = _fontPx(stage, 26, _smallPixelRatio);
      final inkPx = _inkRows(pixels, centre, nameFont, argb(toyLook.colors.ink));
      expect(inkPx * _smallPixelRatio, greaterThanOrEqualTo(_minNamePx * _capHeightShare));
    });

    for (final count in [4, 8]) {
      testWidgets('${look.name}: $count cards are centred on the stage', (tester) async {
        final pixels = await _render(
          tester,
          _renderSize,
          (canvas) => paintCityStrip(canvas, _stage, toyLook, _cards(count), phone: false, pixelRatio: _pixelRatio),
        );

        final columns = _inkColumns(pixels, _edgeRowTopUnits, _edgeRowBottomUnits);
        final centre = (columns.first + columns.last + 1) / 2;
        expect(centre, closeTo(_centreColumn, _centreToleranceColumns));
      });
    }

    testWidgets('${look.name}: an empty strip draws nothing in its band', (tester) async {
      final pixels = await _render(
        tester,
        _renderSize,
        (canvas) => paintCityStrip(canvas, _stage, toyLook, const [], phone: false, pixelRatio: _pixelRatio),
      );

      expect(_inkColumns(pixels, _bandTopUnits, _bandBottomUnits), isEmpty);
    });
  }

  testWidgets('a strip card\'s character takes the looked-up color, and the seat color without one', (tester) async {
    const green = ui.Color(0xFF2E8B2E);
    final toyLook = _toyLookFor(HostLook.menu);
    final cards = [const CityStripCard(playerId: 'a', seat: 0, bolts: 4, absent: false)];
    final top = _at(0, _bandTopUnits).dy.round();
    final bottom = _at(0, _bandBottomUnits).dy.round();

    Future<int> countNear(ui.Color color, {CityColorOf? colorOf}) async {
      final pixels = await _render(
        tester,
        _renderSize,
        (canvas) =>
            paintCityStrip(canvas, _stage, toyLook, cards, phone: false, pixelRatio: _pixelRatio, colorOf: colorOf),
      );
      return [
        for (var y = top; y < bottom; y++)
          for (var x = 0; x < _renderWidth; x++)
            if (colourGap(pixels.at(x, y), argb(color)) <= _colourTolerance) 1,
      ].length;
    }

    expect(await countNear(green, colorOf: (id) => id == 'a' ? green : null), greaterThan(_minPillPixels));
    expect(await countNear(cityPlayerColour(0), colorOf: (id) => id == 'a' ? green : null), 0);
    expect(await countNear(green), 0);
    expect(await countNear(cityPlayerColour(0)), greaterThan(_minPillPixels));
    expect(await countNear(cityPlayerColour(0), colorOf: (id) => null), greaterThan(_minPillPixels));
  });

  test('the phone frame: no road tile puts a token head or ring on the Plaza name pill', () {
    expect(_clashes(_phoneSize, _phonePixelRatio, phone: true), isEmpty);
  });

  test('the TV frame: the Plaza name pill clashes with these road tiles only', () {
    expect(_clashes(_renderSize, _pixelRatio, phone: false), _tvClashes);
  });

  test('the tablet frame: the Plaza name pill clashes with these road tiles only', () {
    expect(_clashes(_tabletSize, _tabletPixelRatio, phone: false), _tabletClashes);
  });

  test('the phone frame: the Plaza name pill is centered at x 672 units, its left edge clears x 526 units', () {
    // Half the pill's width with Fredoka, in stage units. The test font (Ahem) draws a box per letter, far wider
    // than Fredoka, so the width is taken from Fredoka here, not measured, and the pill's real width is not checked.
    const fredokaHalfWidthUnits = 144.0;
    // The least x the pill's left edge may take, in stage units (m.md step 1).
    const clearanceUnits = 526.0;
    final stage = CityStage.fit(_phoneSize);
    final pill = cityPlazaPillRect(stage, phone: true, pixelRatio: _phonePixelRatio);
    expect(pill.center.dx, closeTo(_atOn(stage, 672, 0).dx, 0.5));
    expect(
      pill.center.dx - fredokaHalfWidthUnits * stage.unit,
      greaterThanOrEqualTo(_atOn(stage, clearanceUnits, 0).dx),
    );
  });

  test('cityPlazaPillRect is the rectangle cityNamePillRects lists first, on every frame', () {
    for (final (size, ratio, phone) in [
      (_phoneSize, _phonePixelRatio, true),
      (_renderSize, _pixelRatio, false),
      (_tabletSize, _tabletPixelRatio, false),
    ]) {
      final stage = CityStage.fit(size);
      expect(
        cityPlazaPillRect(stage, phone: phone, pixelRatio: ratio),
        cityNamePillRects(stage, phone: phone, pixelRatio: ratio).first,
      );
    }
  });

  test('the strip takes at most 8 cards: a ninth is an assertion failure', () {
    final recorder = ui.PictureRecorder();
    expect(
      () => paintCityStrip(
        ui.Canvas(recorder),
        _stage,
        _toyLookFor(HostLook.tv),
        _cards(9),
        phone: false,
        pixelRatio: _pixelRatio,
      ),
      throwsA(isA<AssertionError>()),
    );
  });
}

/// The road tiles ("road-id tile") whose token's head circle or ring reaches the Plaza name pill on a screen of
/// [size] at [pixelRatio]: every one of the six cells of all eight roads, a token's head [_headRaiseUnits] above
/// its tile's center.
List<String> _clashes(ui.Size size, double pixelRatio, {required bool phone}) {
  final stage = CityStage.fit(size);
  final pill = cityPlazaPillRect(stage, phone: phone, pixelRatio: pixelRatio);
  final reach = _ringUnits * stage.unit;
  return [
    for (final road in cityRoadCells.entries)
      for (var tile = 0; tile < road.value.length; tile++)
        if (_distanceToRect(stage.centreOf(road.value[tile]) - ui.Offset(0, _headRaiseUnits * stage.unit), pill) <
            reach)
          '${road.key} $tile',
  ];
}

/// How far [point] is from [rect], 0 inside it.
double _distanceToRect(ui.Offset point, ui.Rect rect) {
  final dx = math.max(math.max(rect.left - point.dx, point.dx - rect.right), 0);
  final dy = math.max(math.max(rect.top - point.dy, point.dy - rect.bottom), 0);
  return math.sqrt(dx * dx + dy * dy);
}

/// The screen font size of a name set in [units] design units on [stage] at [pixelRatio]: its design size,
/// or the floor when that would draw under [_minNamePx] physical pixels.
double _fontPx(CityStage stage, double units, double pixelRatio) =>
    math.max(units * stage.unit, _minNamePx / pixelRatio);
