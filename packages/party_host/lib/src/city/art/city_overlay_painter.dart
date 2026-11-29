/// The moving layer of the City Rush board (M17 map3), painted over the cached static map: the road
/// tiles, the gate and its marker, the roadworks cone, the players' characters, the names and the Bolts
/// strip, all on the isometric stage.
library;

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:toy_look/toy_look.dart';

import 'city_character.dart';
import 'city_gate.dart';
import 'city_grid.dart';
import 'city_layout.dart';
import 'city_marks.dart';
import 'city_scene.dart';
import 'city_tiles.dart';

/// How many tiles of a road are drawn as road tiles: the five before the Centre Plaza, which the static
/// layer draws.
const cityRoadTileCount = 5;

/// The index of the Plaza tile on a road: the last cell a token can stand on.
const cityPlazaTileIndex = 5;

/// How high above the fountain cell the roadworks cone's middle stands, in stage units.
const cityConeRiseUnits = 120.0;

/// How half-wide the roadworks cone is, in stage units.
const cityConeHalfUnits = 22.0;

/// How big a token's head is, as a radius in stage units.
const cityTokenHeadUnits = 30.0;

/// Paints one frame of the board's moving layer over the static map: [scene] on the stage that fits [layout].
final class CityOverlayPainter extends CustomPainter {
  /// Paints [scene] on the stage that fits [layout]'s size, in [look]'s colours and shape. [phone] is true on
  /// the phone-host frame, where only the Centre Plaza name shows; [pixelRatio] is the screen's device pixel
  /// ratio, which keeps text readable.
  CityOverlayPainter({
    required this.layout,
    required this.scene,
    required this.look,
    this.minTokenDiameter = 0,
    this.phone = false,
    this.pixelRatio = 1.0,
  });

  /// The size the stage is fitted to.
  final CityLayout layout;

  /// What to paint this frame.
  final CityScene scene;

  /// The colours, outline width and shader to draw in.
  final ToyLook look;

  /// The smallest a token's head may be across, in frame px (the view divides its dp floor by the frame
  /// scale), so a small screen keeps tokens a thumb can see; 0 leaves the size to the stage.
  final double minTokenDiameter;

  /// Whether this is the phone-host frame, which shows fewer names and bigger marks.
  final bool phone;

  /// The screen's device pixel ratio.
  final double pixelRatio;

  /// The radius of a token's head: its share of the stage, but never under half [minTokenDiameter].
  double get tokenRadius => _headRadiusOn(CityStage.fit(layout.size));

  double _headRadiusOn(CityStage stage) => math.max(cityTokenHeadUnits * stage.unit, minTokenDiameter / 2);

  @override
  void paint(Canvas canvas, Size size) {
    final stage = CityStage.fit(layout.size);
    _paintTiles(canvas, stage);
    final gate = scene.gate;
    if (gate != null) {
      paintCityGate(canvas, stage, look, roadId: gate.roadId, tileIndex: gate.tileIndex, open: gate.isOpen);
    }
    if (scene.hasRoadworksCone) _paintCone(canvas, stage);
    _paintTokens(canvas, stage);
    paintCityNames(canvas, stage, look, phone: phone, pixelRatio: pixelRatio);
    paintCityStrip(canvas, stage, look, scene.strip, phone: phone, pixelRatio: pixelRatio);
    if (gate != null) {
      paintCityGateMarker(
        canvas,
        stage,
        look,
        roadId: gate.roadId,
        tileIndex: gate.tileIndex,
        open: gate.isOpen,
        phone: phone,
        pixelRatio: pixelRatio,
      );
    }
  }

  /// Paints the first five tiles of every road, back to front across all roads together. A road nobody
  /// stands on is all unbuilt; the Plaza tile is never built.
  void _paintTiles(Canvas canvas, CityStage stage) {
    final tiles = <({CityCell cell, bool built, int seat})>[];
    for (final road in scene.roads) {
      final cells = cityRoadCells[road.roadId];
      if (cells == null) continue;
      final built = road.isSeated ? road.builtTiles : 0;
      for (var i = 0; i < cityRoadTileCount; i++) {
        tiles.add((cell: cells[i], built: i < built, seat: road.seat));
      }
    }
    tiles.sort((a, b) => _depthOf(a.cell).compareTo(_depthOf(b.cell)));
    for (final tile in tiles) {
      paintCityTile(
        canvas,
        stage,
        tile.cell,
        look,
        built: tile.built,
        stud: tile.built ? cityPlayerColour(tile.seat) : null,
      );
    }
  }

  /// Paints each token's character on its tile centre, back to front.
  void _paintTokens(Canvas canvas, CityStage stage) {
    final standing = <({CityTokenScene token, CityCell cell})>[];
    for (final token in scene.tokens) {
      final cells = cityRoadCells[token.roadId];
      if (cells == null) continue;
      standing.add((token: token, cell: cells[token.tilePosition.clamp(0, cityPlazaTileIndex)]));
    }
    standing.sort((a, b) => _depthOf(a.cell).compareTo(_depthOf(b.cell)));
    final headRadius = _headRadiusOn(stage);
    for (final entry in standing) {
      paintCityCharacter(
        canvas,
        foot: stage.centreOf(entry.cell),
        headRadius: headRadius,
        seat: entry.token.seat,
        look: look,
        absent: entry.token.absent,
      );
    }
  }

  /// Paints the roadworks cone standing above the fountain cell: a triangle in the caution colour.
  void _paintCone(Canvas canvas, CityStage stage) {
    final centre = stage.centreOf(cityPlazaFountainCell) - Offset(0, cityConeRiseUnits * stage.unit);
    final half = cityConeHalfUnits * stage.unit;
    final cone = Path()
      ..moveTo(centre.dx, centre.dy - half)
      ..lineTo(centre.dx + half, centre.dy + half)
      ..lineTo(centre.dx - half, centre.dy + half)
      ..close();
    toyShape(
      canvas,
      cone,
      look.colors.caution,
      ToyShapeStyle(ink: look.colors.ink, outlineWidth: look.sizes.outlineWidth),
      shade: look.shade,
    );
  }

  /// How far back a cell is: nearer the viewer is larger, so smaller values paint first.
  int _depthOf(CityCell cell) => cell.gx + cell.gy;

  @override
  bool shouldRepaint(CityOverlayPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.scene != scene ||
      oldDelegate.look != look ||
      oldDelegate.minTokenDiameter != minTokenDiameter ||
      oldDelegate.phone != phone ||
      oldDelegate.pixelRatio != pixelRatio;
}
