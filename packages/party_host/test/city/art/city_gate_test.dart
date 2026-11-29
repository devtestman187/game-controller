import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show FontWeight, TextDirection, TextPainter, TextSpan;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_gate.dart';
import 'package:party_host/src/city/art/city_gate_anchors.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// The screen the gate is drawn on in the pixel tests: a quarter of the TV room, 0.5 logical
/// pixels per design unit, drawn at 2 physical pixels per logical pixel.
const _renderSize = ui.Size(960, 540);
const _renderRatio = 2.0;

/// The tile every single-tile test draws: tile 2 of the Cog Hill road.
const _roadId = 'cog-hill';
const _tileIndex = 2;

/// How far around the tile's centre the closed and open bridges are compared, in physical pixels.
const _probeHalfPx = 20;

/// The token head a player stands on a tile: its centre raised 27 units above the tile centre, its radius
/// 30 and its ring 37 units: the sign's points must stay further than the ring from the head's center.
const _tokenRaiseUnits = 27.0;
const _tokenRingUnits = 37.0;

/// The marker's sticker shadow drop in stage units. Mirrors city_gate.dart.
const _stickerDropUnits = 4.0;

/// How far past the stage's edge a pill may land and still count as inside: rounding only, in logical pixels.
const _edgeSlackPx = 0.001;

/// Where the fill probe sits, as a share of the pill's height from its left end: inside the rounded cap,
/// before the dot, which starts at 0.4.
const _probeFromLeftShare = 0.2;

/// How far a channel may stray from the fill colour: the look's shader shades the body.
const _fillTolerance = 24;

/// The least height a gate marker may be on screen, in physical pixels.
const _minPhysicalHeightPx = 12.0;

/// The pill's spacing as shares of its height, mirroring city_gate.dart: both pads, the dot's slot, the gap.
const _spacingShare = 2 * 0.4 + 0.6 + 0.25;

/// The pill's text size as a share of its height, and the 12-physical-pixel floor, mirroring city_gate.dart.
const _fontShare = 0.5;
const _minPhysicalFontPx = 12.0;
const _lineShare = 1.25;
const _phoneUnits = 42.0;
const _standardUnits = 30.0;

/// How far above the pill's bottom edge the no-tail probe looks, in stage units: past the sticker shadow.
const _tailProbeUnits = 12.0;

/// One screen the gate marker must clear: its size, its pixel ratio and whether it is the phone host.
typedef _Frame = ({ui.Size size, double ratio, bool phone});

/// The three frames of the map: the TV, the tablet and the phone host, each at its own scale.
const _frames = <_Frame>[
  (size: ui.Size(960, 540), ratio: 2.0, phone: false),
  (size: ui.Size(960, 600), ratio: 1.333, phone: false),
  (size: ui.Size(1200, 540), ratio: 0.667, phone: true),
];

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
final _stage = CityStage.fit(_renderSize);

/// Draws [paint] on a backdrop-filled screen of [_renderSize] at [_renderRatio] and reads back its pixels.
Future<Pixels> _render(WidgetTester tester, void Function(ui.Canvas canvas) paint) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(_renderRatio);
    canvas.drawRect(ui.Offset.zero & _renderSize, ui.Paint()..color = CityPalette.backdrop);
    paint(canvas);
    final size = _renderSize * _renderRatio;
    final image = await recorder.endRecording().toImage(size.width.round(), size.height.round());
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, (_renderSize.width * _renderRatio).round());
}

/// The width of [text] in the pill's font at [fontPx], bold.
double _textWidth(String text, double fontPx) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: ToyType.frame.body.copyWith(fontSize: fontPx, fontWeight: FontWeight.w700),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

void main() {
  testWidgets('a closed bridge and an open one paint different pixels on the tile', (tester) async {
    final cell = cityRoadCells[_roadId]![_tileIndex];
    final closed = await _render(
      tester,
      (canvas) => paintCityGate(canvas, _stage, _look, roadId: _roadId, tileIndex: _tileIndex, open: false),
    );
    final open = await _render(
      tester,
      (canvas) => paintCityGate(canvas, _stage, _look, roadId: _roadId, tileIndex: _tileIndex, open: true),
    );
    final centre = _stage.centreOf(cell) * _renderRatio;
    var differing = 0;
    for (var y = centre.dy.round() - _probeHalfPx; y <= centre.dy.round() + _probeHalfPx; y++) {
      for (var x = centre.dx.round() - _probeHalfPx; x <= centre.dx.round() + _probeHalfPx; x++) {
        if (closed.at(x, y) != open.at(x, y)) differing++;
      }
    }
    expect(differing, greaterThan(0));
  });

  testWidgets('the gate marker paints at the centre of its pill, closed and open', (tester) async {
    for (final open in [false, true]) {
      final rect = cityGateMarkerRect(
        _stage,
        roadId: _roadId,
        tileIndex: _tileIndex,
        open: open,
        phone: false,
        pixelRatio: _renderRatio,
      );
      final pixels = await _render(
        tester,
        (canvas) => paintCityGateMarker(
          canvas,
          _stage,
          _look,
          roadId: _roadId,
          tileIndex: _tileIndex,
          open: open,
          phone: false,
          pixelRatio: _renderRatio,
        ),
      );
      final centre = rect.center * _renderRatio;
      expect(pixels.at(centre.dx.round(), centre.dy.round()), isNot(argb(CityPalette.backdrop)));
    }
  });

  testWidgets('the gate marker has no tail: nothing is painted between the pill and the tile', (tester) async {
    for (final open in [false, true]) {
      final rect = cityGateMarkerRect(
        _stage,
        roadId: _roadId,
        tileIndex: _tileIndex,
        open: open,
        phone: false,
        pixelRatio: _renderRatio,
      );
      final pixels = await _render(
        tester,
        (canvas) => paintCityGateMarker(
          canvas,
          _stage,
          _look,
          roadId: _roadId,
          tileIndex: _tileIndex,
          open: open,
          phone: false,
          pixelRatio: _renderRatio,
        ),
      );
      final tile = _stage.centreOf(cityRoadCells[_roadId]![_tileIndex]) * _renderRatio;
      final belowPill = ui.Offset(rect.center.dx, rect.bottom + _tailProbeUnits * _stage.unit) * _renderRatio;
      final backdrop = argb(CityPalette.backdrop);
      expect(pixels.at(tile.dx.round(), tile.dy.round()), backdrop, reason: 'open $open: tile centre');
      expect(pixels.at(belowPill.dx.round(), belowPill.dy.round()), backdrop, reason: 'open $open: below the pill');
    }
  });

  testWidgets('the pill rect is the tile centre plus the table anchor, and its size is cityGatePillSize', (
    tester,
  ) async {
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      for (final roadId in cityRoadCells.keys) {
        for (var tileIndex = 0; tileIndex <= cityGateLastTile; tileIndex++) {
          for (final open in [false, true]) {
            final rect = cityGateMarkerRect(
              stage,
              roadId: roadId,
              tileIndex: tileIndex,
              open: open,
              phone: frame.phone,
              pixelRatio: frame.ratio,
            );
            final size = cityGatePillSize(open: open, phone: frame.phone, unit: stage.unit, pixelRatio: frame.ratio);
            final anchor = cityGateAnchor(roadId, tileIndex, phone: frame.phone);
            final where = '$roadId tile $tileIndex open $open at ${frame.size} ratio ${frame.ratio}';
            final want = stage.centreOf(cityRoadCells[roadId]![tileIndex]) + anchor * stage.unit;
            expect((rect.center - want).distance, lessThan(_edgeSlackPx), reason: where);
            expect(rect.width, closeTo(size.width, _edgeSlackPx), reason: where);
            expect(rect.height, closeTo(size.height, _edgeSlackPx), reason: where);
          }
        }
      }
    }
  });

  testWidgets('the pill grows past its 30/42 units when the 12 px floor needs it, and is 12 px tall everywhere', (
    tester,
  ) async {
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      final baseUnits = frame.phone ? _phoneUnits : _standardUnits;
      final fontPx = (baseUnits * _fontShare * stage.unit) > _minPhysicalFontPx / frame.ratio
          ? baseUnits * _fontShare * stage.unit
          : _minPhysicalFontPx / frame.ratio;
      for (final open in [false, true]) {
        final size = cityGatePillSize(open: open, phone: frame.phone, unit: stage.unit, pixelRatio: frame.ratio);
        final where = 'open $open at ${frame.size} ratio ${frame.ratio} unit ${stage.unit}';
        expect(size.height * frame.ratio, greaterThanOrEqualTo(_minPhysicalHeightPx), reason: where);
        expect(size.height, greaterThanOrEqualTo(baseUnits * stage.unit), reason: where);
        expect(size.height, greaterThanOrEqualTo(fontPx * _lineShare - _edgeSlackPx), reason: where);
      }
    }
    final phone = _frames.last;
    final phoneStage = CityStage.fit(phone.size);
    final grown = cityGatePillSize(open: false, phone: true, unit: phoneStage.unit, pixelRatio: phone.ratio);
    expect(grown.height, greaterThan(_phoneUnits * phoneStage.unit), reason: 'the 12 px floor grows the phone pill');
  });

  testWidgets('the pill text is exactly "Bridge closed" or "Bridge open": its width is the text plus spacing', (
    tester,
  ) async {
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      for (final open in [false, true]) {
        final size = cityGatePillSize(open: open, phone: frame.phone, unit: stage.unit, pixelRatio: frame.ratio);
        final baseUnits = frame.phone ? _phoneUnits : _standardUnits;
        final fontPx = baseUnits * _fontShare * stage.unit > _minPhysicalFontPx / frame.ratio
            ? baseUnits * _fontShare * stage.unit
            : _minPhysicalFontPx / frame.ratio;
        final text = open ? 'Bridge open' : 'Bridge closed';
        expect(
          size.width,
          closeTo(size.height * _spacingShare + _textWidth(text, fontPx), _edgeSlackPx),
          reason: 'open $open at ${frame.size}',
        );
      }
    }
  });

  testWidgets('the gate marker pill and its sticker shadow stay inside the stage on every road tile and frame', (
    tester,
  ) async {
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      final bounds = stage.rect.inflate(_edgeSlackPx);
      for (final roadId in cityRoadCells.keys) {
        for (var tileIndex = 0; tileIndex <= cityGateLastTile; tileIndex++) {
          for (final open in [false, true]) {
            final rect = cityGateMarkerRect(
              stage,
              roadId: roadId,
              tileIndex: tileIndex,
              open: open,
              phone: frame.phone,
              pixelRatio: frame.ratio,
            );
            final where = '$roadId tile $tileIndex open $open at ${frame.size} ratio ${frame.ratio}';
            expect(rect.top, greaterThanOrEqualTo(bounds.top), reason: 'the pill leaves the stage on top at $where');
            expect(
              rect.bottom + _stickerDropUnits * stage.unit,
              lessThanOrEqualTo(bounds.bottom),
              reason: 'the pill shadow leaves the stage at the bottom at $where',
            );
            expect(rect.left, greaterThanOrEqualTo(bounds.left), reason: 'left at $where');
            expect(rect.right, lessThanOrEqualTo(bounds.right), reason: 'right at $where');
          }
        }
      }
    }
  });

  testWidgets('the sign and pole stay outside the token ring of a token standing on tile 0 of every road', (
    tester,
  ) async {
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      for (final roadId in cityRoadCells.keys) {
        final head = stage.centreOf(cityRoadCells[roadId]![0]) - ui.Offset(0, _tokenRaiseUnits * stage.unit);
        for (final point in cityGateSignPoints(stage, roadId: roadId, tileIndex: 0)) {
          expect(
            (point - head).distance,
            greaterThan(_tokenRingUnits * stage.unit),
            reason: '$roadId sign point $point at ${frame.size}',
          );
        }
      }
    }
  });

  testWidgets('the pill clears the head of a token standing on its own tile on every road tile and frame', (
    tester,
  ) async {
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      for (final roadId in cityRoadCells.keys) {
        for (var tileIndex = 0; tileIndex <= cityGateLastTile; tileIndex++) {
          final head = stage.centreOf(cityRoadCells[roadId]![tileIndex]) - ui.Offset(0, _tokenRaiseUnits * stage.unit);
          for (final open in [false, true]) {
            final rect = cityGateMarkerRect(
              stage,
              roadId: roadId,
              tileIndex: tileIndex,
              open: open,
              phone: frame.phone,
              pixelRatio: frame.ratio,
            );
            final nearest = ui.Offset(
              head.dx.clamp(rect.left, rect.right).toDouble(),
              head.dy.clamp(rect.top, rect.bottom).toDouble(),
            );
            expect(
              (nearest - head).distance,
              greaterThan(_tokenRingUnits * stage.unit),
              reason: '$roadId tile $tileIndex open $open at ${frame.size}',
            );
          }
        }
      }
    }
  });

  test('a bad road or tile earns an error from the anchor table, the pill rect and the bridge', () {
    expect(() => cityGateAnchor('nowhere', 0, phone: false), throwsArgumentError);
    expect(() => cityGateAnchor(_roadId, -1, phone: false), throwsRangeError);
    expect(() => cityGateAnchor(_roadId, cityGateLastTile + 1, phone: true), throwsRangeError);
    expect(
      () => cityGateMarkerRect(
        _stage,
        roadId: 'nowhere',
        tileIndex: 0,
        open: false,
        phone: false,
        pixelRatio: _renderRatio,
      ),
      throwsArgumentError,
    );
    expect(
      () => cityGateMarkerRect(
        _stage,
        roadId: _roadId,
        tileIndex: cityGateLastTile + 1,
        open: false,
        phone: false,
        pixelRatio: _renderRatio,
      ),
      throwsRangeError,
    );
    expect(() => cityGateSignPoints(_stage, roadId: _roadId, tileIndex: -1), throwsRangeError);
  });

  testWidgets('the closed marker pill is filled gateClosedFill and the open one gateOpenFill', (tester) async {
    for (final open in [false, true]) {
      final rect = cityGateMarkerRect(
        _stage,
        roadId: _roadId,
        tileIndex: _tileIndex,
        open: open,
        phone: false,
        pixelRatio: _renderRatio,
      );
      final pixels = await _render(
        tester,
        (canvas) => paintCityGateMarker(
          canvas,
          _stage,
          _look,
          roadId: _roadId,
          tileIndex: _tileIndex,
          open: open,
          phone: false,
          pixelRatio: _renderRatio,
        ),
      );
      final probe = ui.Offset(rect.left + rect.height * _probeFromLeftShare, rect.center.dy) * _renderRatio;
      final expected = argb(open ? CityPalette.gateOpenFill : CityPalette.gateClosedFill);
      final got = pixels.at(probe.dx.round(), probe.dy.round());
      expect(
        colourGap(got, expected),
        lessThanOrEqualTo(_fillTolerance),
        reason: 'open $open: got ${got.toRadixString(16)}, want ${expected.toRadixString(16)}',
      );
    }
  });
}
