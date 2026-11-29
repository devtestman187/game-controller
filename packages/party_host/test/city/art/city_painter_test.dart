import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import '../../support/pixels.dart';

const _tvSize = Size(1920, 1080);
const _boardSize = Size(960, 540);

/// How far a probed colour may differ from the palette colour per channel: the fills are flat, so the
/// margin only absorbs the engine's rounding of the colour blend.
const _colourTolerance = 2;

/// The share the Cog Hill back house's roof is lightened toward white, as the painter lightens its roofs.
const _roofLightenShare = 0.45;

/// The Cog Hill back house is 0.5 tile widths tall at 0.6 scale, so its roof sits 0.3 tiles up.
const _backHouseHeightTiles = 0.3;

/// How far below the Plaza fountain's centre the pool is probed, in design units: below the pillar, which
/// stands on the centre, and inside the pool's 33-unit height.
const _poolProbeUnits = 10.0;

/// The board side face probe sits 2 pixels below the bottom vertex and 2 pixels left of it: inside the left
/// face, whose 8.4-unit depth is 4.2 pixels at this size, and clear of the face's outline.
const _faceDepthInsetPx = 2.0;
const _faceEdgeInsetPx = 2.0;

/// The left and right faces are the board darkened toward black by these shares, as the painter draws them.
const _leftFaceDarkenShare = 0.30;
const _rightFaceDarkenShare = 0.46;

/// How far above the board's top vertex the probe sits, in pixels.
const _aboveVertexPx = 8.0;
const _phonePortrait = Size(360, 640);
const _phoneLandscape = Size(640, 360);
const _otherRoadLength = 4;

/// [CityRules.standard] with another road length: only that tunable differs.
CityRules _rulesWithRoadLength(int roadLength) {
  const base = CityRules.standard;
  return CityRules(
    tileCost: base.tileCost,
    tileCostSmallNight: base.tileCostSmallNight,
    tileCostLargeNight: base.tileCostLargeNight,
    largeNightFrom: base.largeNightFrom,
    placementBolts: base.placementBolts,
    lastGameMultiplier: base.lastGameMultiplier,
    saveBonus: base.saveBonus,
    buildCap: base.buildCap,
    roadLength: roadLength,
    nightGames: base.nightGames,
    gateGame: base.gateGame,
    gatePickSeconds: base.gatePickSeconds,
    corners: base.corners,
    laneSuffix: base.laneSuffix,
  );
}

/// A board for [players] players: the first four corners, then the lanes beside them.
Board _boardFor(int players, CityRules rules) {
  final starts = [
    for (final corner in rules.corners) (id: corner, laneOf: null),
    for (final corner in rules.corners) (id: '$corner${rules.laneSuffix}', laneOf: corner),
  ];
  return Board(
    districts: [
      for (final start in starts.take(players))
        District(
          id: start.id,
          laneOf: start.laneOf,
          road: [for (var i = 0; i < rules.roadLength - 1; i++) Tile('${start.id}/t$i'), Plaza('${start.id}/plaza')],
        ),
    ],
  );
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
}

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

CityPainter _painter(Size size, CityStaticCache cache, {int players = 8}) {
  final rules = CityRules.standard;
  final board = _boardFor(players, rules);
  return CityPainter(
    layout: CityLayout.compute(size: size, board: board, rules: rules),
    board: board,
    look: _look(),
    cache: cache,
  );
}

Future<void> _untilBuilt(WidgetTester tester, CityStaticCache cache, void Function() trigger) async {
  final done = Completer<void>();
  void onBuilt() {
    if (!done.isCompleted) done.complete();
  }

  cache.addListener(onBuilt);
  trigger();
  await tester.runAsync(() => done.future);
  cache.removeListener(onBuilt);
}

/// Whether the diamond ([top, right, bottom, left] corners) and [room] overlap: the room's point nearest the
/// diamond's centre lies inside the diamond, which is where |dx| / halfWidth + |dy| / halfHeight < 1.
bool _diamondTouches(List<Offset> diamond, Rect room) {
  final centre = (diamond[0] + diamond[2]) / 2;
  final halfWidth = (diamond[1].dx - diamond[3].dx) / 2;
  final halfHeight = (diamond[2].dy - diamond[0].dy) / 2;
  final nearest = Offset(centre.dx.clamp(room.left, room.right), centre.dy.clamp(room.top, room.bottom));
  return (nearest.dx - centre.dx).abs() / halfWidth + (nearest.dy - centre.dy).abs() / halfHeight < 1;
}

void main() {
  group('CityLayout', () {
    for (final size in [_tvSize, _phonePortrait, _phoneLandscape]) {
      final rules = CityRules.standard;
      final screen = Offset.zero & size;
      final stage = CityStage.fit(size);
      for (var players = 2; players <= 8; players++) {
        test('$players players at $size: tile rects inside the screen, centres on the stage', () {
          final board = _boardFor(players, rules);
          final layout = CityLayout.compute(size: size, board: board, rules: rules);
          for (final district in board.districts) {
            for (var i = 0; i < rules.roadLength; i++) {
              expect(screen.expandToInclude(layout.tileRect(district.id, i)), screen);
              expect(layout.tileCenter(district.id, i), stage.centreOf(cityRoadCells[district.id]![i]));
            }
            expect(screen.expandToInclude(layout.districtRect(district.id)), screen);
          }
        });
      }

      test('at $size: the Plaza centre is the stage centre of tile (6, 6) and a tile is the stage tile width', () {
        final layout = CityLayout.compute(size: size, board: _boardFor(8, rules), rules: rules);
        expect(layout.plazaCenter, stage.centreOf((gx: 6, gy: 6)));
        expect(layout.tileSize, stage.tileWidth);
      });

      test('at $size: the HUD overlap check reports a room on the Plaza tile and none far from it', () {
        final plaza = stage.diamond((gx: 6, gy: 6));
        final centre = stage.centreOf((gx: 6, gy: 6));
        final onTile = Rect.fromCenter(center: centre, width: stage.tileWidth, height: stage.tileWidth);
        final farAway = onTile.shift(Offset(0, 4 * stage.tileWidth));
        expect(_diamondTouches(plaza, onTile), isTrue);
        expect(_diamondTouches(plaza, farAway), isFalse);
      });

      test('at $size: no road, Plaza or house tile reaches into a HUD room', () {
        final rooms = [for (final room in cityHudRooms) cityScreenRect(stage, room)];
        final cells = <CityCell>{
          for (final road in cityRoadCells.values) ...road,
          for (final block in cityDistrictBlocks.values)
            for (var dx = 0; dx < 2; dx++)
              for (var dy = 0; dy < 2; dy++) (gx: block.gx + dx, gy: block.gy + dy),
        };
        for (final cell in cells) {
          final diamond = stage.diamond(cell);
          for (final room in rooms) {
            expect(_diamondTouches(diamond, room), isFalse, reason: '$cell reaches into $room');
          }
        }
      });
    }

    test('a lane takes its corner house block; an unknown road or district and a bad index are refused', () {
      final rules = CityRules.standard;
      final layout = CityLayout.compute(size: _tvSize, board: _boardFor(8, rules), rules: rules);
      expect(layout.districtRect('cog-hill-lane'), layout.districtRect('cog-hill'));
      expect(() => layout.districtRect('nowhere'), throwsArgumentError);
      expect(() => layout.tileCenter('nowhere', 0), throwsArgumentError);
      expect(() => layout.tileCenter('cog-hill', rules.roadLength), throwsRangeError);
    });

    test('a road that is not roadLength tiles long is refused', () {
      final board = _boardFor(2, CityRules.standard);
      expect(
        () => CityLayout.compute(size: _tvSize, board: board, rules: _rulesWithRoadLength(_otherRoadLength)),
        throwsArgumentError,
      );
    });
  });

  group('CityStaticCache', () {
    testWidgets('builds the static layer once per size and again when the size changes', (tester) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);
      final canvas = _CountingCanvas();
      final tv = _painter(_tvSize, cache);
      await _untilBuilt(tester, cache, () => tv.paint(canvas, _tvSize));
      expect(cache.buildCount, 1);
      tv.paint(canvas, _tvSize);
      tv.paint(canvas, _tvSize);
      expect(cache.buildCount, 1);
      final phone = _painter(_phonePortrait, cache);
      await _untilBuilt(tester, cache, () => phone.paint(canvas, _phonePortrait));
      expect(cache.buildCount, 2);
      expect(cache.imageFor(_tvSize), isNull);
      expect(cache.imageFor(_phonePortrait), isNotNull);
    });

    testWidgets('a cached frame is one drawImageRect and no static draws', (tester) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);
      final painter = _painter(_phoneLandscape, cache);
      await _untilBuilt(tester, cache, () => painter.paint(_CountingCanvas(), _phoneLandscape));
      final canvas = _CountingCanvas();
      painter.paint(canvas, _phoneLandscape);
      expect(canvas.count('drawImageRect'), 1);
      expect(canvas.calls.keys.toList(), ['Symbol("drawImageRect")']);
    });

    testWidgets('the first frame of a size draws the layer directly, with the Canvas fallback', (tester) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);
      expect(_look().shade, isNull);
      final canvas = _CountingCanvas();
      final painter = _painter(_phonePortrait, cache);
      await _untilBuilt(tester, cache, () => painter.paint(canvas, _phonePortrait));
      expect(canvas.count('drawImageRect'), 0);
      expect(canvas.count('drawPath'), greaterThan(0));
    });
  });

  group('CityStaticCache failures and disposal', () {
    const small = Size(16, 16);
    const bigger = Size(32, 32);
    void draw(Canvas canvas) => canvas.drawRect(Offset.zero & small, Paint());

    testWidgets('a failing build logs once, keeps no image and a later request retries', (tester) async {
      final logs = <String>[];
      final cache = CityStaticCache(log: logs.add);
      addTearDown(cache.dispose);
      var notified = 0;
      cache.addListener(() => notified++);
      await tester.runAsync(() => cache.build(Size.zero, draw));
      expect(logs, hasLength(1));
      expect(cache.imageFor(Size.zero), isNull);
      expect(notified, 0);
      cache.request(Size.zero, draw);
      expect(cache.buildCount, 2, reason: 'the failed size is wanted again, not stuck');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.runAsync(() => cache.build(small, draw));
      expect(cache.imageFor(small), isNotNull);
      expect(notified, 1);
    });

    testWidgets('dispose during a build leaves no image and no notification', (tester) async {
      final cache = CityStaticCache();
      var notified = 0;
      cache.addListener(() => notified++);
      await tester.runAsync(() async {
        final building = cache.build(small, draw);
        cache.dispose();
        await building;
      });
      expect(cache.imageFor(small), isNull);
      expect(notified, 0);
    });

    testWidgets('a size change during a build keeps only the newest size', (tester) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);
      var notified = 0;
      cache.addListener(() => notified++);
      await tester.runAsync(() async {
        final first = cache.build(small, draw);
        final second = cache.build(bigger, draw);
        await Future.wait([first, second]);
      });
      expect(cache.imageFor(small), isNull);
      expect(cache.imageFor(bigger), isNotNull);
      expect(notified, 1);
    });
  });

  group('CityPainter in a screen', () {
    test('paint refuses a size the layout was not built for', () {
      final painter = _painter(_tvSize, CityStaticCache());
      expect(() => painter.paint(_CountingCanvas(), _phonePortrait), throwsAssertionError);
    });

    for (final size in [_tvSize, _phonePortrait, _phoneLandscape]) {
      testWidgets('$size paints under every look without an error', (tester) async {
        await forEachLook(tester, (look) async {
          final cache = CityStaticCache();
          addTearDown(cache.dispose);
          final built = Completer<void>();
          cache.addListener(() {
            if (!built.isCompleted) built.complete();
          });
          final rules = CityRules.standard;
          final board = _boardFor(8, rules);
          await pumpHostLook(
            tester,
            look,
            size: size,
            screen: Builder(
              builder: (context) => CustomPaint(
                size: size,
                painter: CityPainter(
                  layout: CityLayout.compute(size: size, board: board, rules: rules),
                  board: board,
                  look: ToyLookScope.of(context),
                  cache: cache,
                ),
              ),
            ),
          );
          await tester.runAsync(() => built.future);
          await tester.pump();
          expect(cache.buildCount, 1, reason: '$look at $size');
          expect(tester.takeException(), isNull);
        });
      });
    }
  });

  group('CityPainter static board', () {
    testWidgets('the stage corner is the backdrop', (tester) async {
      final pixels = await _staticPixels(tester, _painter(_boardSize, CityStaticCache()), _boardSize);
      expect(pixels.at(4, 4), argb(CityPalette.backdrop));
    });

    testWidgets('a board cell centre is a checker colour, not the backdrop', (tester) async {
      const cell = (gx: 6, gy: 0);
      expect(cityTreeCells(), isNot(contains(cell)), reason: 'a tree on the probe would hide the tile');
      final centre = CityStage.fit(_boardSize).centreOf(cell);
      final pixels = await _staticPixels(tester, _painter(_boardSize, CityStaticCache()), _boardSize);
      final probe = pixels.at(centre.dx.round(), centre.dy.round());
      final nearBoard = colourGap(probe, argb(CityPalette.board)) <= _colourTolerance;
      final nearTray = colourGap(probe, argb(CityPalette.tray)) <= _colourTolerance;
      expect(nearBoard || nearTray, isTrue, reason: 'probe was ${probe.toRadixString(16)}');
    });

    testWidgets('the Cog Hill back house roof is its district colour lightened', (tester) async {
      final stage = CityStage.fit(_boardSize);
      // Off the roof centre: the district's lamp pole stands on the board's top corner and crosses the centre.
      final roof = stage.project(0.75, 0.25, _backHouseHeightTiles);
      final pixels = await _staticPixels(tester, _painter(_boardSize, CityStaticCache()), _boardSize);
      final roofColour = cityLighten(CityPalette.districtColour('cog-hill'), _roofLightenShare);
      final probe = pixels.at(roof.dx.round(), roof.dy.round());
      expect(
        colourGap(probe, argb(roofColour)),
        lessThanOrEqualTo(_colourTolerance),
        reason: 'probe was ${probe.toRadixString(16)} at $roof',
      );
    });

    testWidgets('the Plaza fountain pool is sky blue, not the board', (tester) async {
      final stage = CityStage.fit(_boardSize);
      final pool = stage.centreOf(cityPlazaFountainCell) + Offset(0, _poolProbeUnits * stage.unit);
      final pixels = await _staticPixels(tester, _painter(_boardSize, CityStaticCache()), _boardSize);
      expect(pixels.at(pool.dx.round(), pool.dy.round()), argb(CityPalette.sky));
    });

    testWidgets('below the board bottom vertex, outside the diamond, is the backdrop', (tester) async {
      // Below 0.84 of the height (454 px at 540) and outside the glow, which ends 341 px from the centre.
      final pixels = await _staticPixels(tester, _painter(_boardSize, CityStaticCache()), _boardSize);
      expect(pixels.at(100, 500), argb(CityPalette.backdrop));
      expect(pixels.at(860, 500), argb(CityPalette.backdrop));
    });

    testWidgets('the board side face hangs below the bottom vertex', (tester) async {
      final stage = CityStage.fit(_boardSize);
      final bottom = stage.project(cityGridSide.toDouble(), cityGridSide.toDouble());
      final probe = bottom + const Offset(-_faceEdgeInsetPx, _faceDepthInsetPx);
      final pixels = await _staticPixels(tester, _painter(_boardSize, CityStaticCache()), _boardSize);
      final face = cityDarken(CityPalette.board, _leftFaceDarkenShare);
      expect(
        colourGap(pixels.at(probe.dx.round(), probe.dy.round()), argb(face)),
        lessThanOrEqualTo(_colourTolerance),
        reason: 'probe at $probe',
      );
    });

    testWidgets('above the board top vertex is not a side face', (tester) async {
      final stage = CityStage.fit(_boardSize);
      final top = stage.project(0, 0);
      final probe = top - const Offset(0, _aboveVertexPx);
      final pixels = await _staticPixels(tester, _painter(_boardSize, CityStaticCache()), _boardSize);
      final probed = pixels.at(probe.dx.round(), probe.dy.round());
      // The glow reaches this high, so the probe is not the backdrop; it must only avoid the slab's faces.
      for (final share in [_leftFaceDarkenShare, _rightFaceDarkenShare]) {
        expect(colourGap(probed, argb(cityDarken(CityPalette.board, share))), greaterThan(_colourTolerance));
      }
    });
  });
}

/// The static layer of [painter] drawn once onto an image of [size], read back as pixels.
Future<Pixels> _staticPixels(WidgetTester tester, CityPainter painter, Size size) async {
  final recorder = ui.PictureRecorder();
  painter.paintStatic(ui.Canvas(recorder));
  final picture = recorder.endRecording();
  final image = (await tester.runAsync(() => picture.toImage(size.width.round(), size.height.round())))!;
  final data = (await tester.runAsync(() => image.toByteData()))!;
  picture.dispose();
  return Pixels(data.buffer.asUint8List(), image.width);
}
