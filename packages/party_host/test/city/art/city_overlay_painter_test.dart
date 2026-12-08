import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_gate.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_paint_spec.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import '../../support/pixels.dart';
import 'city_art_support.dart';

/// The screen the overlay is drawn on: a quarter of the TV room, so the stage is 0.5 px per design unit and a
/// tile's diamond is 60 px wide and 30 px tall.
const _renderWidth = 960;
const _renderHeight = 540;
const _renderSize = ui.Size(960, 540);

/// How far below a tile's centre a probe sits, in px: inside the top diamond and clear of the stud, the centre
/// line and the tray's dashed inset, and under the Center Plaza's name pill, which covers the tiles above it.
const _probeBelowPx = 8.0;

/// How far a channel may stray from its colour and still count as that colour: the look's shader shades a body.
const _colourTolerance = 24;

/// The four corner roads, five tiles each, are what four players leave on the board.
const _tilesPerRoad = 5;
const _fourPlayers = 4;
const _eightPlayers = 8;
const _twoPlayers = 2;
const _gateTile = 3;
const _cornerRoadTiles = 20;
const _allRoadTiles = 40;
const _districtNames = 4;

ToyLook _lookOf(HostLook look) => ToyLook.build(palette: ToyPalette.sunny, tv: look == HostLook.tv);

/// The roads and gate [players] players make on the standard board, with no token, strip or cone, so a probe on
/// a tile reads the tile and not a character standing near it.
CityScene _tilesFor(int players, {Map<String, int> built = const {}, Gate? gate}) {
  final scene = _sceneFor(players, built: built, gate: gate);
  return CityScene(roads: scene.roads, tokens: const [], gate: scene.gate, hasRoadworksCone: false, strip: const []);
}

/// The scene [players] players make on the standard board, each on their own road's Plaza tile.
CityScene _sceneFor(int players, {Map<String, int> built = const {}, Bolts? bolts, Gate? gate}) {
  final board = boardFor(players);
  if (gate != null) board.placeGate(gate);
  return CityScene.from(
    CitySnapshot(
      board: board,
      rules: CityRules.standard,
      tilesBuilt: built,
      tokens: [
        for (var i = 0; i < players; i++)
          Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: cityPlazaTileIndex),
      ],
      bolts: bolts,
      hasRoadworks: false,
    ),
  );
}

CityOverlayPainter _painterOf(CityScene scene, HostLook look, {bool phone = false, CityColorOf? colorOf}) =>
    CityOverlayPainter(
      layout: CityLayout.compute(size: _renderSize, board: standardBoard(), rules: CityRules.standard),
      scene: scene,
      look: _lookOf(look),
      paint: CityPaintSpec(phone: phone),
      colorOf: colorOf,
    );

/// Draws [scene] on a backdrop-filled screen of [_renderSize] and reads back its pixels.
Future<Pixels> _render(
  WidgetTester tester,
  CityScene scene,
  HostLook look, {
  bool phone = false,
  CityColorOf? colorOf,
}) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _renderSize);
    canvas.drawRect(ui.Offset.zero & _renderSize, ui.Paint()..color = CityPalette.backdrop);
    _painterOf(scene, look, phone: phone, colorOf: colorOf).paint(canvas, _renderSize);
    final image = await recorder.endRecording().toImage(_renderWidth, _renderHeight);
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, _renderWidth);
}

/// The pixel [_probeBelowPx] below the centre of tile [index] of [roadId], 0xRRGGBB.
int _tileProbe(Pixels pixels, String roadId, int index) {
  final centre = CityStage.fit(_renderSize).centreOf(cityRoadCells[roadId]![index]);
  return pixels.at(centre.dx.round(), (centre.dy + _probeBelowPx).round());
}

bool _isColour(int pixel, Color colour) => colourGap(pixel, argb(colour)) <= _colourTolerance;

/// How many of the first five tiles of the roads in [roadIds] show [colour] at their probe. The Center Plaza's
/// name pill hides the last tile of some roads, so a count over all eight roads is made by [_roadTileCalls].
int _tilesShowing(Pixels pixels, Iterable<String> roadIds, Color colour) => [
  for (final id in roadIds)
    for (var i = 0; i < _tilesPerRoad; i++)
      if (_isColour(_tileProbe(pixels, id, i), colour)) 1,
].length;

/// How many of the first five tiles of the roads in [roadIds] have their probe clear of the Plaza's name pill,
/// which now sits over the tiles beside the fountain.
int _tilesClearOfPill(Iterable<String> roadIds) {
  final stage = CityStage.fit(_renderSize);
  final rect = cityNamePillRects(stage, phone: true, pixelRatio: 1).first;
  final pill = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
  return [
    for (final id in roadIds)
      for (var i = 0; i < _tilesPerRoad; i++)
        if (!pill.contains(stage.centreOf(cityRoadCells[id]![i]).translate(0, _probeBelowPx))) 1,
  ].length;
}

/// A canvas that only counts what it is asked to draw, by method name.
class _CountingCanvas implements Canvas {
  final calls = <String, int>{};

  /// The turn of the canvas is read from this; an identity matrix means "not turned".
  @override
  Float64List getTransform() => Matrix4.identity().storage;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString();
    calls[name] = (calls[name] ?? 0) + 1;
    return null;
  }

  int count(String name) => calls['Symbol("$name")'] ?? 0;

  /// Every call made so far, of any method.
  int get total => calls.values.fold(0, (sum, count) => sum + count);
}

/// The canvas calls one unbuilt tile makes.
int _unbuiltTileCalls(HostLook look) {
  final canvas = _CountingCanvas();
  paintCityTile(canvas, CityStage.fit(_renderSize), (gx: 2, gy: 2), _lookOf(look), built: false);
  return canvas.total;
}

/// The canvas calls [scene] makes beyond an empty scene's: its road tiles, whatever the names cover.
int _roadTileCalls(CityScene scene, HostLook look) {
  final empty = _CountingCanvas();
  _painterOf(_emptyScene, look, phone: true).paint(empty, _renderSize);
  final canvas = _CountingCanvas();
  _painterOf(scene, look, phone: true).paint(canvas, _renderSize);
  return canvas.total - empty.total;
}

const _emptyScene = CityScene(roads: [], tokens: [], gate: null, hasRoadworksCone: false, strip: []);

/// How many text paragraphs [scene] paints, which is how many names, labels and Bolts numbers there are.
int _paragraphs(CityScene scene, HostLook look, {required bool phone}) {
  final canvas = _CountingCanvas();
  _painterOf(scene, look, phone: phone).paint(canvas, _renderSize);
  return canvas.count('drawParagraph');
}

/// A screen the overlay is drawn on: its [name], size in screen pixels, device pixel ratio and whether it is the
/// phone host's frame.
typedef _Frame = ({String name, ui.Size size, double pixelRatio, bool phone});

const _tvFrame = (name: 'TV', size: ui.Size(960, 540), pixelRatio: 2.0, phone: false);
const _frames = [
  _tvFrame,
  (name: 'tablet', size: ui.Size(960, 600), pixelRatio: 1.333, phone: false),
  (name: 'phone host', size: ui.Size(1200, 540), pixelRatio: 0.667, phone: true),
];

/// Where a token's head centre is above its foot, as a share of the head radius (as the head test above).
const _headCentreShare = 0.9;

/// How far below the head's centre the pill probe sits, as a share of the head radius: the head's centre is
/// 6 units above the pill's top, so the probe sits inside both the head's plain body colour and the pill.
const _probeBelowHeadCentreShare = 0.3;

/// The widest the Plaza pill may be on the TV, in stage units: about 200 wanted, a little leeway for the font.
const _maxPlazaPillUnits = 210.0;

/// The fountain's star top on the stage, in stage units, and how far above it the pill's bottom may end.
const _fountainTopUnits = 448.0;
const _maxPillGapUnits = 60.0;

CityOverlayPainter _painterAt(CityScene scene, _Frame frame) => CityOverlayPainter(
  layout: CityLayout.compute(size: frame.size, board: standardBoard(), rules: CityRules.standard),
  scene: scene,
  look: _lookOf(HostLook.tv),
  paint: CityPaintSpec(phone: frame.phone, pixelRatio: frame.pixelRatio),
);

/// Draws [painter] on a backdrop-filled screen of [size] and reads back its pixels.
Future<Pixels> _renderAt(WidgetTester tester, CityOverlayPainter painter, ui.Size size) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & size);
    canvas.drawRect(ui.Offset.zero & size, ui.Paint()..color = CityPalette.backdrop);
    painter.paint(canvas, size);
    final image = await recorder.endRecording().toImage(size.width.round(), size.height.round());
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, size.width.round());
}

void main() {
  for (final look in HostLook.values) {
    group('CityOverlayPainter in the ${look.name} look at $_renderSize', () {
      testWidgets('4 players draw 20 dark road tiles, none built, and no lane', (tester) async {
        final pixels = await _render(tester, _tilesFor(_fourPlayers), look, phone: true);

        expect(_roadTileCalls(_tilesFor(_fourPlayers), look), _cornerRoadTiles * _unbuiltTileCalls(look));
        expect(_tilesShowing(pixels, CityRules.standard.corners, CityPalette.cream), 0);
        final lanes = [for (final corner in CityRules.standard.corners) '$corner${CityRules.standard.laneSuffix}'];
        expect(_tilesShowing(pixels, lanes, CityPalette.tray), 0, reason: 'no lane is drawn for seats 5 to 8');
      });

      testWidgets('8 players draw 40 road tiles, and the Cog Hill and Lantern Ridge lanes show the tray colour', (
        tester,
      ) async {
        final pixels = await _render(tester, _tilesFor(_eightPlayers), look, phone: true);

        expect(_roadTileCalls(_tilesFor(_eightPlayers), look), _allRoadTiles * _unbuiltTileCalls(look));
        const lanes = ['cog-hill-lane', 'lantern-ridge-lane'];
        expect(_tilesShowing(pixels, lanes, CityPalette.tray), _tilesClearOfPill(lanes));
      });

      testWidgets('2 players still draw all 4 corner roads, dark and unbuilt', (tester) async {
        final pixels = await _render(tester, _tilesFor(_twoPlayers), look, phone: true);

        expect(_roadTileCalls(_tilesFor(_twoPlayers), look), _cornerRoadTiles * _unbuiltTileCalls(look));
        expect(_tilesShowing(pixels, ['pepper-park', 'lantern-ridge'], CityPalette.tray), 2 * _tilesPerRoad);
      });

      testWidgets('a road with no token stays dark even when the game counts built tiles on it', (tester) async {
        final scene = _tilesFor(_twoPlayers, built: const {'pepper-park': 3});
        final pixels = await _render(tester, scene, look, phone: true);

        expect(_tilesShowing(pixels, ['pepper-park'], CityPalette.tray), _tilesPerRoad);
      });

      testWidgets('built tiles are cream with the owner\'s stud, unbuilt tiles are dark', (tester) async {
        final scene = _tilesFor(_fourPlayers, built: const {'pepper-park': 2});
        final pixels = await _render(tester, scene, look, phone: true);
        final seat = citySeatOf('pepper-park');
        final centre = CityStage.fit(_renderSize).centreOf(cityRoadCells['pepper-park']![0]);

        expect(_isColour(_tileProbe(pixels, 'pepper-park', 0), CityPalette.cream), isTrue);
        expect(_isColour(_tileProbe(pixels, 'pepper-park', 1), CityPalette.cream), isTrue);
        expect(_isColour(_tileProbe(pixels, 'pepper-park', 2), CityPalette.tray), isTrue);
        expect(_tilesShowing(pixels, ['pepper-park'], CityPalette.cream), 2);
        final stud = pixels.at(centre.dx.round(), centre.dy.round());
        expect(
          colourGap(stud, argb(cityPlayerColour(seat))),
          lessThanOrEqualTo(_colourTolerance),
          reason: 'stud at tile 0',
        );
      });

      testWidgets('the Plaza is never drawn as built: 6 built draws exactly 5 built tiles', (tester) async {
        final scene = _tilesFor(_fourPlayers, built: const {'cog-hill': 6});
        final pixels = await _render(tester, scene, look, phone: true);

        expect(_tilesShowing(pixels, ['cog-hill'], CityPalette.cream), _tilesClearOfPill(['cog-hill']));
        // Every road's Plaza tile, 6 built against 5 built. The name pill hides some of them, so only the
        // tiles whose probe lies outside the pill are compared, and there must be some.
        final cornerRoads = CityRules.standard.corners;
        final six = await _render(
          tester,
          _tilesFor(_fourPlayers, built: {for (final id in cornerRoads) id: 6}),
          look,
          phone: true,
        );
        final five = await _render(
          tester,
          _tilesFor(_fourPlayers, built: {for (final id in cornerRoads) id: 5}),
          look,
          phone: true,
        );
        final stage = CityStage.fit(_renderSize);
        final pill = cityNamePillRects(stage, phone: true, pixelRatio: 1).first.inflate(1);
        final visible = [
          for (final id in cornerRoads)
            if (!pill.contains(stage.centreOf(cityRoadCells[id]![cityPlazaTileIndex]).translate(0, _probeBelowPx))) id,
        ];

        expect(visible, isNotEmpty, reason: 'at least one Plaza tile is clear of the name pill');
        for (final id in visible) {
          expect(
            _tileProbe(six, id, cityPlazaTileIndex),
            _tileProbe(five, id, cityPlazaTileIndex),
            reason: '$id: the Plaza tile looks the same with 6 built as with 5',
          );
        }
      });

      testWidgets('a token\'s head is its seat colour, whatever order the players joined in', (tester) async {
        final stage = CityStage.fit(_renderSize);
        const seat1 = CityTokenScene(playerId: 'z', seat: 1, roadId: 'candy-harbour', tilePosition: 0, absent: false);
        const seat2 = CityTokenScene(playerId: 'a', seat: 2, roadId: 'pepper-park', tilePosition: 0, absent: false);
        const scene = CityScene(roads: [], tokens: [seat2, seat1], gate: null, hasRoadworksCone: false, strip: []);
        final pixels = await _render(tester, scene, look, phone: true);
        final headRadius = _painterOf(scene, look).tokenRadius;

        int head(CityTokenScene token) {
          final foot = stage.centreOf(cityRoadCells[token.roadId]![token.tilePosition]);
          // Left of the middle, clear of the face drawn on the head.
          final centre = foot.translate(-headRadius * 0.7, -headRadius * 0.9);
          return pixels.at(centre.dx.round(), centre.dy.round());
        }

        expect(colourGap(head(seat2), argb(cityPlayerColour(2))), lessThanOrEqualTo(_colourTolerance));
        expect(colourGap(head(seat1), argb(cityPlayerColour(1))), lessThanOrEqualTo(_colourTolerance));
        expect(colourGap(argb(cityPlayerColour(2)), argb(cityPlayerColour(1))), greaterThan(_colourTolerance));
      });

      testWidgets('a gate paints its bridge on its tile and its marker, shut or open', (tester) async {
        final stage = CityStage.fit(_renderSize);
        const gate = Gate(roadId: 'cog-hill', tileIndex: _gateTile, kind: GateKind.brokenBridge);
        final without = await _render(tester, _tilesFor(_fourPlayers), look, phone: true);
        final shut = await _render(tester, _tilesFor(_fourPlayers, gate: gate), look, phone: true);
        final marker = cityGateMarkerRect(
          stage,
          roadId: 'cog-hill',
          tileIndex: _gateTile,
          open: false,
          phone: true,
          pixelRatio: 1,
        );

        expect(_tileProbe(shut, 'cog-hill', _gateTile), isNot(_tileProbe(without, 'cog-hill', _gateTile)));
        final inside = ui.Offset(marker.left + marker.height / 2, marker.center.dy);
        expect(shut.at(inside.dx.round(), inside.dy.round()), isNot(without.at(inside.dx.round(), inside.dy.round())));
      });

      test('phone:false shows the 4 district names and the Center Plaza, phone:true only the Plaza', () {
        final scene = _sceneFor(_fourPlayers);

        final badges = scene.tokens.length; // each token paints a seat number badge, not a name
        expect(_paragraphs(scene, look, phone: true), 1 + badges);
        expect(_paragraphs(scene, look, phone: false), 1 + badges + _districtNames);
      });

      test('the Bolts strip adds its numbers to the names when Bolts are shown', () {
        final without = _paragraphs(_sceneFor(_fourPlayers), look, phone: true);
        final strip = _paragraphs(_sceneFor(_fourPlayers, bolts: const Bolts({'p0': 3})), look, phone: true);

        expect(strip, greaterThan(without));
      });
    });
  }

  for (final frame in _frames) {
    group('the Center Plaza pill on the ${frame.name} frame', () {
      // The phone pill sits clear of every token (map3fix3 plaza1), so only the TV and tablet pills sit under a token.
      if (!frame.phone) {
        testWidgets('a token standing under the pill is painted over it', (tester) async {
          final stage = CityStage.fit(frame.size);
          final scene = _sceneFor(1);
          final pill = cityNamePillRects(stage, phone: frame.phone, pixelRatio: frame.pixelRatio).first;
          final painter = _painterAt(scene, frame);
          final foot = stage.centreOf(cityRoadCells['cog-hill']![cityPlazaTileIndex]);
          final head = foot.translate(0, painter.tokenRadius * (_probeBelowHeadCentreShare - _headCentreShare));
          final pixels = await _renderAt(tester, painter, frame.size);

          expect(pill.contains(head), isTrue, reason: 'the token stands under the pill: $head in $pill');
          final pixel = pixels.at(head.dx.round(), head.dy.round());
          expect(colourGap(pixel, argb(cityPlayerColour(0))), lessThanOrEqualTo(_colourTolerance));
        });
      }
      test('the pill stays inside the stage', () {
        final stage = CityStage.fit(frame.size);
        final stageRect = stage.origin & ui.Size(cityStageWidth * stage.unit, cityStageHeight * stage.unit);
        final pills = cityNamePillRects(stage, phone: frame.phone, pixelRatio: frame.pixelRatio);

        expect(pills, hasLength(frame.phone ? 1 : 1 + _districtNames));
        for (final pill in pills) {
          expect(stageRect.contains(pill.topLeft) && stageRect.contains(pill.bottomRight), isTrue, reason: '$pill');
        }
      });
    });
  }

  test('the Plaza pill is at most about 210 units wide on the TV and ends within 60 units above the fountain top', () {
    final stage = CityStage.fit(_tvFrame.size);
    final pill = cityNamePillRects(stage, phone: false, pixelRatio: _tvFrame.pixelRatio).first;
    final bottomUnits = (pill.bottom - stage.origin.dy) / stage.unit;

    expect(pill.width / stage.unit, lessThanOrEqualTo(_maxPlazaPillUnits));
    expect(bottomUnits, lessThanOrEqualTo(_fountainTopUnits));
    expect(bottomUnits, greaterThanOrEqualTo(_fountainTopUnits - _maxPillGapUnits));
  });

  group('a color lookup gives the chosen color to the token and the stud, and an unknown player keeps the seat', () {
    const green = Color(0xFF2E8B2E);
    Color? chosen(String id) => id == 'a' || id == 'p2' ? green : null;

    testWidgets('a token\'s head is the looked-up color, and another player\'s stays the seat color', (tester) async {
      final stage = CityStage.fit(_renderSize);
      const seat1 = CityTokenScene(playerId: 'z', seat: 1, roadId: 'candy-harbour', tilePosition: 0, absent: false);
      const seat2 = CityTokenScene(playerId: 'a', seat: 2, roadId: 'pepper-park', tilePosition: 0, absent: false);
      const scene = CityScene(roads: [], tokens: [seat2, seat1], gate: null, hasRoadworksCone: false, strip: []);
      final pixels = await _render(tester, scene, HostLook.menu, phone: true, colorOf: chosen);
      final headRadius = _painterOf(scene, HostLook.menu).tokenRadius;

      int head(CityTokenScene token) {
        final foot = stage.centreOf(cityRoadCells[token.roadId]![token.tilePosition]);
        final centre = foot.translate(0, -headRadius * 0.9);
        return pixels.at(centre.dx.round(), centre.dy.round());
      }

      expect(colourGap(head(seat2), argb(green)), lessThanOrEqualTo(_colourTolerance));
      expect(colourGap(head(seat2), argb(cityPlayerColour(2))), greaterThan(_colourTolerance));
      expect(colourGap(head(seat1), argb(cityPlayerColour(1))), lessThanOrEqualTo(_colourTolerance));
    });

    testWidgets('a built tile\'s stud is the color of the player whose token stands on that road', (tester) async {
      final scene = _sceneFor(_fourPlayers, built: const {'pepper-park': 2, 'candy-harbour': 1});
      final pixels = await _render(tester, scene, HostLook.menu, phone: true, colorOf: chosen);
      int stud(String roadId) {
        final centre = CityStage.fit(_renderSize).centreOf(cityRoadCells[roadId]![0]);
        return pixels.at(centre.dx.round(), centre.dy.round());
      }

      expect(colourGap(stud('pepper-park'), argb(green)), lessThanOrEqualTo(_colourTolerance));
      expect(colourGap(stud('candy-harbour'), argb(cityPlayerColour(1))), lessThanOrEqualTo(_colourTolerance));
    });

    test('shouldRepaint follows what the lookup says for the tokens, not the closure it is', () {
      final layout = CityLayout.compute(size: _renderSize, board: standardBoard(), rules: CityRules.standard);
      final look = _lookOf(HostLook.menu);
      final scene = _sceneFor(_fourPlayers);
      CityOverlayPainter of(CityColorOf? lookup) =>
          CityOverlayPainter(layout: layout, scene: scene, look: look, colorOf: lookup);

      expect(of(chosen).shouldRepaint(of((id) => chosen(id))), isFalse);
      expect(of(chosen).shouldRepaint(of((id) => id == 'p3' ? green : null)), isTrue);
      expect(of(chosen).shouldRepaint(of(null)), isTrue);
      expect(of(null).shouldRepaint(of(chosen)), isTrue);
      expect(of(null).shouldRepaint(of((id) => null)), isFalse);
    });
  });

  test('shouldRepaint is false for the same inputs, and true for a new scene or another paint spec', () {
    final layout = CityLayout.compute(size: _renderSize, board: standardBoard(), rules: CityRules.standard);
    final look = _lookOf(HostLook.menu);
    final scene = _sceneFor(_fourPlayers);
    final same = CityOverlayPainter(layout: layout, scene: scene, look: look);

    expect(same.shouldRepaint(CityOverlayPainter(layout: layout, scene: scene, look: look)), isFalse);
    expect(same.shouldRepaint(CityOverlayPainter(layout: layout, scene: _sceneFor(_twoPlayers), look: look)), isTrue);
    for (final other in const [
      CityPaintSpec(phone: true),
      CityPaintSpec(pixelRatio: 2),
      CityPaintSpec(minTokenDiameter: 10),
    ]) {
      expect(same.shouldRepaint(CityOverlayPainter(layout: layout, scene: scene, look: look, paint: other)), isTrue);
    }
    const spec = CityPaintSpec(phone: true, pixelRatio: 2);
    final withSpec = CityOverlayPainter(layout: layout, scene: scene, look: look, paint: spec);
    expect(withSpec.shouldRepaint(CityOverlayPainter(layout: layout, scene: scene, look: look, paint: spec)), isFalse);
  });
}
