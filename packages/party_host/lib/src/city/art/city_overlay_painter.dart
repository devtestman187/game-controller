/// The moving layer of the City Rush board (M17 map3), painted over the cached static map: the road
/// tiles, the gate and its marker, the roadworks cone, the players' characters, the names and the Bolts
/// strip, all on the isometric stage.
library;

import 'dart:math' as math;

import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart' show ValueListenable, mapEquals;
import 'package:flutter/rendering.dart';
import 'package:toy_look/toy_look.dart';

import '../../ui/opening_scrim.dart' show OpeningScrimPainter;
import 'city_character.dart';
import 'city_character_look.dart';
import 'city_gate.dart';
import 'city_grid.dart';
import 'city_layout.dart';
import 'city_marks.dart';
import 'city_opening_label.dart' show paintCityPlazaLabel;
import 'city_opening_layer.dart';
import 'city_paint_spec.dart';
import 'city_plan.dart';
import 'city_scene.dart';
import 'city_tiles.dart';
import 'city_token_glide.dart';

/// How many tiles of a road are drawn as road tiles: the five before the Center Plaza, which the static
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
  /// Paints [scene] on the stage that fits [layout]'s size, in [look]'s colours and shape, as [paint] says
  /// (on the phone-host frame only the Center Plaza name shows).
  CityOverlayPainter({
    required this.layout,
    required this.scene,
    required this.look,
    CityPaintSpec paint = const CityPaintSpec(),
    this.colorOf,
    this.opening,
    this.plan,
    this.clock,
    this.happySince = const {},
    this.daylight = false,
    this.showNames = true,
    this.tokenRise = const {},
    this.tokenGlide,
    this.scrim,
  }) : spec = paint,
       super(repaint: clock);

  /// A night scrim drawn after the road tiles, gate and cone and before the names, the opening's marks and the
  /// tokens: the tiles it leaves lit show at full brightness, the rest of the map is dimmed. Null draws none.
  final OpeningScrimPainter? scrim;

  /// Tokens gliding from the tiles they stood on to their own. Null leaves every token on its tile.
  final CityTokenGlide? tokenGlide;

  /// How high above its tile each token's character is drawn, by player id, in head radii. A player not listed stands
  /// on the tile. The map lobby uses it to drop a joining token in and lift a leaving one away.
  final Map<String, double> tokenRise;

  /// Whether the unbuilt road tiles are the sunny light grey. Off is the night tray.
  final bool daylight;

  /// Whether the district and Center Plaza name pills are drawn.
  final bool showNames;

  /// The size the stage is fitted to.
  final CityLayout layout;

  /// What to paint this frame.
  final CityScene scene;

  /// The colours, outline width and shader to draw in.
  final ToyLook look;

  /// How this screen is drawn on. Named `paint` in the constructor; the field has another name because
  /// [paint] is the painting method.
  final CityPaintSpec spec;

  /// The color each player chose, by player id, for tokens, studs and strip cards. Null, or a null answer for a
  /// player, keeps that player's seat color.
  final CityColorOf? colorOf;

  /// What the opening adds over the map (name tags, landing rings, lit roads). Null paints the map as it is.
  final CityOpeningMarks? opening;

  /// The tiles the phone has planned, tinted under the tokens, with their chip over them. Null paints none.
  final CityPlan? plan;

  /// The map clock, in seconds, that moves the characters' faces and bob; it is also what repaints this painter.
  /// Null (life off) paints the characters still, with a smile.
  final ValueListenable<double>? clock;

  /// The clock time at which each player's tile last went up, by player id: that player cheers for a second.
  final Map<String, double> happySince;

  /// What [token]'s character shows now: from the clock, or the still smile without one.
  CityCharacterLook lookOf(CityTokenScene token) => cityCharacterLook(
    t: clock?.value,
    seat: token.seat,
    absent: token.absent,
    happySince: happySince[token.playerId],
  );

  /// The radius of a token's head: its share of the stage, but never under half the spec's minimum diameter.
  double get tokenRadius => _headRadiusOn(layout.stage);

  double _headRadiusOn(CityStage stage) => math.max(cityTokenHeadUnits * stage.unit, spec.minTokenDiameter / 2);

  @override
  void paint(Canvas canvas, Size size) {
    final stage = layout.stage;
    _paintTiles(canvas, stage);
    final planned = plan;
    if (planned != null) paintCityPlanTiles(canvas, stage, planned, _roadColour(planned.roadId));
    final gate = scene.gate;
    if (gate != null) {
      paintCityGate(canvas, stage, look, roadId: gate.roadId, tileIndex: gate.tileIndex, open: gate.isOpen);
    }
    if (scene.hasRoadworksCone) _paintCone(canvas, stage);
    scrim?.paint(canvas, size);
    // On the opening's lit-road frames the Plaza name is drawn by the opening, after the roads.
    final plazaName = (opening?.litProgress ?? 0) <= 0;
    // A camera view (the joined phone's) names the Plaza with the opening's label and pointer, which stays with the
    // Plaza however the map is placed; the fitted maps keep their own pill.
    final pointed = layout.camera != null && plazaName;
    if (showNames) {
      paintCityNames(canvas, stage, look, phone: spec.phone, pixelRatio: spec.pixelRatio, plaza: plazaName && !pointed);
      if (pointed) paintCityPlazaLabel(canvas, stage, look);
    }
    paintCityOpening(opening, canvas, stage, scene, look, colorOf, tokenRadius, () => _paintTokens(canvas, stage));
    if (planned != null) {
      paintCityPlanChip(canvas, stage, look, planned, avoid: _tokenBoxes(stage), bounds: layout.camera?.visible);
    }
    paintCityStrip(canvas, stage, look, scene.strip, phone: spec.phone, pixelRatio: spec.pixelRatio, colorOf: colorOf);
    if (gate != null) {
      paintCityGateMarker(
        canvas,
        stage,
        look,
        roadId: gate.roadId,
        tileIndex: gate.tileIndex,
        open: gate.isOpen,
        phone: spec.phone,
        pixelRatio: spec.pixelRatio,
      );
    }
  }

  /// Paints the first five tiles of every road, back to front across all roads together. A road nobody
  /// stands on is all unbuilt; the Plaza tile is never built.
  void _paintTiles(Canvas canvas, CityStage stage) {
    final tiles = <({CityCell cell, bool built, int seat, Color? chosen})>[];
    // A built road is a seated road, so the player whose token stands on it owns its studs.
    final ownerOf = {for (final token in scene.tokens.reversed) token.roadId: token.playerId};
    for (final road in scene.roads) {
      final cells = cityRoadCells[road.roadId];
      if (cells == null) continue;
      final built = road.isSeated ? road.builtTiles : 0;
      final owner = ownerOf[road.roadId];
      final chosen = owner == null ? null : colorOf?.call(owner);
      for (var i = 0; i < cityRoadTileCount; i++) {
        tiles.add((cell: cells[i], built: i < built, seat: road.seat, chosen: chosen));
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
        daylight: daylight,
        stud: tile.built ? tile.chosen ?? cityPlayerColour(tile.seat) : null,
      );
    }
  }

  /// The color of the road [roadId]'s owner: the one its built tiles' studs have.
  Color _roadColour(String roadId) {
    final owner = scene.tokens.where((token) => token.roadId == roadId).firstOrNull;
    return (owner == null ? null : colorOf?.call(owner.playerId)) ?? cityPlayerColour(citySeatOf(roadId));
  }

  /// The boxes the tokens fill on the screen (head and foot), so a chip keeps clear of them.
  List<Rect> _tokenBoxes(CityStage stage) {
    final radius = _headRadiusOn(stage);
    return [
      for (final token in scene.tokens)
        if (cityRoadCells[token.roadId] case final cells?)
          Rect.fromCenter(
            center: stage.centreOf(cells[token.tilePosition.clamp(0, cityPlazaTileIndex)]) - Offset(0, radius * 1.1),
            width: radius * 2.4,
            height: radius * 3.4,
          ),
    ];
  }

  /// Where [token]'s foot is on the screen now: on its tile's centre, or, while it glides, on the way there from the
  /// tile it came from, eased in and out.
  Offset tokenFoot(CityTokenScene token) {
    final cells = cityRoadCells[token.roadId];
    if (cells == null) throw ArgumentError.value(token.roadId, 'token', 'no such road');
    return _footOf(layout.stage, token, cells[token.tilePosition.clamp(0, cityPlazaTileIndex)]);
  }

  Offset _footOf(CityStage stage, CityTokenScene token, CityCell cell) {
    final home = stage.centreOf(cell);
    final glide = tokenGlide;
    final from = glide?.from[token.playerId];
    final fromCells = from == null ? null : cityRoadCells[from.roadId];
    if (glide == null || from == null || fromCells == null || glide.progress >= 1) return home;
    final start = stage.centreOf(fromCells[from.tile.clamp(0, cityPlazaTileIndex)]);
    return Offset.lerp(start, home, Curves.easeInOut.transform(glide.progress.clamp(0.0, 1.0)))!;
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
      final moment = lookOf(entry.token);
      paintCityCharacter(
        canvas,
        foot: _footOf(stage, entry.token, entry.cell) - Offset(0, (tokenRise[entry.token.playerId] ?? 0) * headRadius),
        headRadius: headRadius,
        seat: entry.token.seat,
        look: look,
        absent: entry.token.absent,
        pixelRatio: spec.pixelRatio,
        color: colorOf?.call(entry.token.playerId),
        face: moment.face,
        bob: moment.bob * headRadius,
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

  /// Whether the lookup says something different for a token's player than [old]'s did. The lookup is a closure
  /// that is new on every build, so it is compared by its answers for the players on the board, not by identity.
  bool _colorsChangedFrom(CityOverlayPainter old) {
    final now = colorOf;
    final before = old.colorOf;
    if (identical(now, before)) return false;
    return scene.tokens.any((token) => now?.call(token.playerId) != before?.call(token.playerId));
  }

  @override
  bool shouldRepaint(CityOverlayPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.scene != scene ||
      oldDelegate.look != look ||
      oldDelegate.spec != spec ||
      oldDelegate.opening != opening ||
      oldDelegate.plan != plan ||
      oldDelegate.daylight != daylight ||
      oldDelegate.showNames != showNames ||
      !identical(oldDelegate.clock, clock) ||
      !mapEquals(oldDelegate.happySince, happySince) ||
      !mapEquals(oldDelegate.tokenRise, tokenRise) ||
      oldDelegate.tokenGlide != tokenGlide ||
      oldDelegate.scrim != scrim ||
      _colorsChangedFrom(oldDelegate);
}
