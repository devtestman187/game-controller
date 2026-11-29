import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import '../../support/toy_fonts.dart';
import 'city_art_support.dart';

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
const _gatePlayers = 4;

/// How many different tiles the players' tokens spread over, so the roads show different built lengths.
const _tileSpread = 4;

/// The Bolts each player holds in the renders.
const _boltsHeld = 3;

/// One gate shot: the road and tile the gate stands on. Upper is a tile with gx + gy <= 12, lower one
/// with gx + gy > 12, and edge an outer tile 0 of a corner road, close to the stage's bottom edge.
typedef _GateShot = ({String name, String roadId, int tileIndex});

const _gateShots = <_GateShot>[
  (name: 'upper', roadId: 'cog-hill', tileIndex: 2),
  (name: 'lower', roadId: 'pepper-park', tileIndex: 2),
  (name: 'edge', roadId: 'pepper-park', tileIndex: 0),
];

/// The centre-line gate shot: the gate on tile 3 of Cog Hill (4,4), a token on its tile 1 (3,3) and one on
/// tile 0 of its lane (4,2). Each token stands on the last built tile of its road (built - 1).
const _centreGateRoadId = 'cog-hill';
const _centreGateTile = 3;
const _centreGateTokenTile = 1;
const _centreGateLaneId = 'cog-hill-lane';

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

/// A board of [players] districts, tokens spread over different tiles, with every road built to its token.
CitySnapshot _snapshotFor(int players) {
  final board = boardFor(players);
  final tokens = [
    for (var i = 0; i < players; i++)
      Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 1 + i % _tileSpread),
  ];
  return _snapshot(board, tokens);
}

/// The 4-player board with the gate on [shot]: one token on the gate's tile and one on the tile before it.
CitySnapshot _gateSnapshot(_GateShot shot) {
  final board = boardFor(_gatePlayers)
    ..placeGate(Gate(roadId: shot.roadId, tileIndex: shot.tileIndex, kind: GateKind.brokenBridge));
  final others = [
    for (final district in board.districts)
      if (district.id != shot.roadId) district.id,
  ];
  final tokens = [
    Token(playerId: 'p0', roadId: shot.roadId, tilePosition: shot.tileIndex),
    for (var i = 0; i < others.length; i++) Token(playerId: 'p${i + 1}', roadId: others[i], tilePosition: 1),
    if (shot.tileIndex > 0) Token(playerId: 'p$_gatePlayers', roadId: shot.roadId, tilePosition: shot.tileIndex - 1),
  ];
  return _snapshot(board, tokens);
}

/// The 4-player board with the gate on the centre line (4,4) and tokens on (3,3) and on the lane tile (4,2).
CitySnapshot _centreGateSnapshot() {
  final board = boardFor(_gatePlayers)
    ..placeGate(const Gate(roadId: _centreGateRoadId, tileIndex: _centreGateTile, kind: GateKind.brokenBridge));
  final tokens = [
    const Token(playerId: 'p0', roadId: _centreGateRoadId, tilePosition: _centreGateTokenTile),
    const Token(playerId: 'p1', roadId: _centreGateLaneId, tilePosition: 0),
  ];
  return _snapshot(board, tokens);
}

/// The snapshot of [tokens] on [board]. Each road's built count is one past its highest token, so the token
/// stands on the last built tile, as CityNight.build leaves it (the token on built - 1).
CitySnapshot _snapshot(Board board, List<Token> tokens) => CitySnapshot(
  board: board,
  rules: CityRules.standard,
  tilesBuilt: _builtCountsOf(tokens),
  tokens: tokens,
  bolts: Bolts({for (final token in tokens) token.playerId: _boltsHeld}),
  hasRoadworks: false,
);

/// Each road's built count: one more than the highest tile a token on that road stands on.
Map<String, int> _builtCountsOf(List<Token> tokens) {
  final built = <String, int>{};
  for (final token in tokens) {
    final tilesOnRoad = token.tilePosition + 1;
    if (tilesOnRoad > (built[token.roadId] ?? 0)) built[token.roadId] = tilesOnRoad;
  }
  return built;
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
const _plazaName = 'Centre Plaza';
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
          final png = await _renderPng(tester, frame, _snapshotFor(players));
          await _writeAndCheck(tester, directory, '${frame.name}-${players}p.png', png);
        }
      });

      testWidgets('the gate shots with a pill and a token on the gate tile decode to a PNG that is not blank', (
        tester,
      ) async {
        for (final shot in _gateShots) {
          final png = await _renderPng(tester, frame, _gateSnapshot(shot));
          await _writeAndCheck(tester, directory, 'gate-${shot.name}-${frame.name}.png', png);
        }
      });

      testWidgets('the centre-line gate at (4,4) with tokens on (3,3) and the lane tile (4,2) decodes to a PNG', (
        tester,
      ) async {
        final png = await _renderPng(tester, frame, _centreGateSnapshot());
        await _writeAndCheck(tester, directory, 'gate-centre-${frame.name}.png', png);
      });
    });
  }
}
