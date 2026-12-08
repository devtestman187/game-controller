import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';
import 'city_art_support.dart';
import 'city_render_fixture.dart';

/// The size the painter draws on in these tests, in pixels (one pixel per logical unit).
const _paintWidth = 960;
const _paintHeight = 540;
const _paintSize = ui.Size(960, 540);

/// The most one colour channel may differ for two pixels to count as the same colour.
const _colourTolerance = 24;

/// How far above the foot, in head radii, the head probe sits: inside the head, clear of the body.
const _headProbeShare = 0.9;

/// How far left of the head's middle, in head radii, the head probe sits: clear of the face drawn on the head.
const _headSideShare = 0.7;

/// A two-player night after two stub rounds: p1 holds 10 Bolts and p2 holds 6, enough for p1 to build two tiles.
CityNight _nightWithBolts() {
  final night = CityNight.start(playerIds: const ['p1', 'p2']);
  night.applyRound(const StubRoundPlacing());
  night.applyRound(const StubRoundPlacing());
  return night;
}

/// The token of [playerId] as the scene draws it.
CityTokenScene _sceneToken(CitySnapshot snapshot, String playerId) =>
    CityScene.from(snapshot).tokens.singleWhere((token) => token.playerId == playerId);

/// The layout of [night]'s board on the TV room, so tile centres can be compared.
CityLayout _layoutOf(CityNight night) => CityLayout.compute(size: tvSize, board: night.board, rules: night.rules);

/// Every snapshot the render fixture builds, by a name for the test.
Map<String, CitySnapshot> _fixtureSnapshots() => {
  for (final players in [2, 4, 6, 8]) '${players}p': snapshotFor(players),
  for (final shot in gateShots) 'gate ${shot.name}': gateSnapshot(shot),
  'gate centre': centreGateSnapshot(),
};

/// The tokens of [snapshot] grouped by the road they stand on.
Map<String, List<Token>> _tokensByRoad(CitySnapshot snapshot) {
  final byRoad = <String, List<Token>>{};
  for (final token in snapshot.tokens) {
    byRoad.putIfAbsent(token.roadId, () => []).add(token);
  }
  return byRoad;
}

/// The token of [tokens] that stands furthest along its road.
Token _frontOf(List<Token> tokens) => tokens.reduce((a, b) => a.tilePosition >= b.tilePosition ? a : b);

/// The painter for [snapshot]'s scene with only [token] in it, so nothing else covers its pixels.
CityOverlayPainter _painterAlone(CitySnapshot snapshot, Token token) {
  final scene = CityScene.from(snapshot);
  return CityOverlayPainter(
    layout: CityLayout.compute(size: _paintSize, board: snapshot.board, rules: snapshot.rules),
    scene: CityScene(
      roads: const [],
      tokens: [scene.tokens.singleWhere((own) => own.playerId == token.playerId)],
      gate: null,
      hasRoadworksCone: false,
      strip: const [],
    ),
    look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
  );
}

/// Draws [painter] on a plain screen and reads the pixels back.
Future<Pixels> _paint(WidgetTester tester, CityOverlayPainter painter) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _paintSize);
    painter.paint(canvas, _paintSize);
    final image = await recorder.endRecording().toImage(_paintWidth, _paintHeight);
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, _paintWidth);
}

void main() {
  group('a token stands on the last built tile of its road, max(0, built - 1)', () {
    test('after a build of two and three crew tiles, p1 stands on tile 1 and p2 on tile 2', () {
      final night = _nightWithBolts();
      night.build('p1', 2);
      for (var i = 0; i < 3; i++) {
        night.crewBuild('p2');
      }
      final snapshot = citySnapshot(night);
      final layout = _layoutOf(night);

      final p1 = _sceneToken(snapshot, 'p1');
      final p2 = _sceneToken(snapshot, 'p2');
      expect(night.tilesBuilt('p1'), 2);
      expect(p1.tilePosition, 1, reason: 'two built tiles, so the token is on the second');
      expect(night.tilesBuilt('p2'), 3);
      expect(p2.tilePosition, 2, reason: 'three built tiles, so the token is on the third');

      for (final token in [p1, p2]) {
        final built = night.tilesBuilt(token.playerId);
        final lastBuilt = layout.tileCenter(token.roadId, built - 1);
        final nextUnbuilt = layout.tileCenter(token.roadId, built);
        expect(layout.tileCenter(token.roadId, token.tilePosition), lastBuilt, reason: '${token.playerId} centre');
        expect(
          layout.tileCenter(token.roadId, token.tilePosition),
          isNot(nextUnbuilt),
          reason: '${token.playerId} next',
        );
      }
    });

    test('with no tile built, the token stands on tile 0', () {
      final night = _nightWithBolts();
      final snapshot = citySnapshot(night);

      expect(night.tilesBuilt('p1'), 0);
      expect(_sceneToken(snapshot, 'p1').tilePosition, 0);
      expect(_sceneToken(snapshot, 'p2').tilePosition, 0);
    });

    test('six tiles built put p1 on the Plaza, the last tile of the road', () {
      final night = _nightWithBolts();
      night.build('p1', 2);
      for (var i = 0; i < 4; i++) {
        night.crewBuild('p1');
      }
      final token = _sceneToken(citySnapshot(night), 'p1');
      final plazaIndex = night.rules.roadLength - 1;

      expect(night.tilesBuilt('p1'), night.rules.roadLength);
      expect(token.tilePosition, plazaIndex, reason: 'six built tiles, so the token is on the Plaza');
      // Each road's own Plaza tile is its last tile, so its centre is not the tile before it.
      final layout = _layoutOf(night);
      expect(layout.tileCenter(token.roadId, plazaIndex), isNot(layout.tileCenter(token.roadId, plazaIndex - 1)));
    });
  });

  group('the render fixture puts each road\'s front token on the last built tile, max(0, built - 1)', () {
    for (final entry in _fixtureSnapshots().entries) {
      final snapshot = entry.value;

      test('${entry.key}: the front token of every road stands on built - 1', () {
        for (final MapEntry(key: roadId, value: tokens) in _tokensByRoad(snapshot).entries) {
          final lastBuilt = math.max(0, (snapshot.tilesBuilt[roadId] ?? 0) - 1);
          expect(_frontOf(tokens).tilePosition, lastBuilt, reason: '$roadId front token');
        }
      });

      testWidgets('${entry.key}: the painter draws the front token on the centre of tile built - 1, not tile built', (
        tester,
      ) async {
        final stage = CityStage.fit(_paintSize);
        for (final MapEntry(key: roadId, value: tokens) in _tokensByRoad(snapshot).entries) {
          final built = snapshot.tilesBuilt[roadId] ?? 0;
          final front = _frontOf(tokens);
          final painter = _painterAlone(snapshot, front);
          final pixels = await _paint(tester, painter);
          final seatColour = argb(cityPlayerColour(painter.scene.tokens.single.seat));

          int headAt(int tile) {
            final foot = stage.centreOf(cityRoadCells[roadId]![tile.clamp(0, cityPlazaTileIndex)]);
            final head = foot.translate(-painter.tokenRadius * _headSideShare, -painter.tokenRadius * _headProbeShare);
            return pixels.at(head.dx.round(), head.dy.round());
          }

          expect(colourGap(headAt(built - 1), seatColour), lessThanOrEqualTo(_colourTolerance), reason: '$roadId last');
          // A road with nothing built still has its token on the start tile 0, so there is no other tile to compare.
          if (built > 0) {
            expect(colourGap(headAt(built), seatColour), greaterThan(_colourTolerance), reason: '$roadId next');
          }
        }
      });
    }
  });
}
