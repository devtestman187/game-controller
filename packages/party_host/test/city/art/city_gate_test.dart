import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_gate.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// The screen the gate is drawn on in the pixel tests: a quarter of the TV room, 0.5 logical
/// pixels per design unit, drawn at 2 physical pixels per logical pixel.
const _renderSize = ui.Size(960, 540);
const _renderRatio = 2.0;

/// The tile every single-tile test draws: tile 2 of the Cog Hill road, which is clear of the Plaza.
const _roadId = 'cog-hill';
const _tileIndex = 2;

/// How far around the tile's centre the closed and open bridges are compared, in physical pixels.
const _probeHalfPx = 20;

/// The token head a player stands on a tile: its centre raised 27 units above the tile centre, and
/// its radius, both in design units.
const _tokenRaiseUnits = 27.0;
const _tokenRadiusUnits = 30.0;

/// The Plaza name's box on the stage: centred at (960, 572) and 280 by 44 units.
const _plazaNameCentreUnits = ui.Offset(960, 572);
const _plazaNameSizeUnits = ui.Size(280, 44);
const _stripTopUnits = 930.0;

/// The least height a gate marker may be on screen, in physical pixels.
const _minPhysicalHeightPx = 12.0;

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

/// Whether a circle of [radius] around [centre] reaches into [rect].
bool _circleHits(ui.Rect rect, ui.Offset centre, double radius) {
  final nearest = ui.Offset(
    math.min(math.max(centre.dx, rect.left), rect.right),
    math.min(math.max(centre.dy, rect.top), rect.bottom),
  );
  return (nearest - centre).distance < radius;
}

/// The token heads a gate marker must clear: the head on the gate's own tile and the one on the
/// road's previous tile (a token stands on the last built tile, the gate on the next unbuilt one).
List<({ui.Offset centre, double radius})> _tokenHeads(CityStage stage, String roadId, int tileIndex) => [
  for (final index in [tileIndex, if (tileIndex > 0) tileIndex - 1])
    (
      centre: stage.centreOf(cityRoadCells[roadId]![index]) - ui.Offset(0, _tokenRaiseUnits * stage.unit),
      radius: _tokenRadiusUnits * stage.unit,
    ),
];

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

  testWidgets(
    'the gate marker clears the token heads of its tile and the previous tile, and the Plaza name, on every road tile and frame',
    (tester) async {
      for (final frame in _frames) {
        final stage = CityStage.fit(frame.size);
        final plazaName = ui.Rect.fromCenter(
          center: stage.origin + _plazaNameCentreUnits * stage.unit,
          width: _plazaNameSizeUnits.width * stage.unit,
          height: _plazaNameSizeUnits.height * stage.unit,
        );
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
              final hit = _tokenHeads(
                stage,
                roadId,
                tileIndex,
              ).where((head) => _circleHits(rect, head.centre, head.radius));
              expect(hit, isEmpty, reason: 'a token head is covered at $where');
              expect(
                rect.bottom,
                lessThan(_stripTopUnits * stage.unit + stage.origin.dy),
                reason: 'the Bolts strip is covered at $where',
              );
              expect(rect.overlaps(plazaName), isFalse, reason: 'the Plaza name is covered at $where');
              expect(
                stage.rect.inflate(0.001).contains(rect.topLeft) &&
                    stage.rect.inflate(0.001).contains(rect.bottomRight),
                isTrue,
                reason: where,
              );
              expect(rect.height * frame.ratio, greaterThanOrEqualTo(_minPhysicalHeightPx), reason: where);
            }
          }
        }
      }
    },
  );
}
