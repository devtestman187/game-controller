/// The moving layer of the City Rush board (M17 map3), painted over the cached static map: the road
/// tiles, the gate and its marker, the roadworks cone, the players' characters, the names and the Bolts
/// strip, all on the isometric stage.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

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
import 'city_opening_layer.dart';
import 'city_paint_spec.dart';
import 'city_pawn_sprites.dart' show CityPawnSprites;
import 'city_plan.dart';
import 'city_road_theme.dart';
import 'city_scene.dart';
import 'city_tiles.dart';
import 'city_token_glide.dart';
import 'city_v7_roads.dart';

/// How many tiles of a road are drawn as road tiles: the five before the Center Plaza, which the static
/// layer draws.
const cityRoadTileCount = 5;

/// The index of the Plaza tile on a road: the last cell a token can stand on.
const cityPlazaTileIndex = 5;

/// The stud on a built tile, as city_tiles.dart draws it: an ellipse 20 by 10 stage units with a 1.4 unit ink outline.
const _studWidthUnits = 20.0;
const _studHeightUnits = 10.0;
const _studOutlineUnits = 1.4;

/// The lantern pool's strongest alpha at night: under the pale-ground lift cap of 0.08 (cityGlowCaps).
const cityLanternPoolAlpha = 0.06;

/// How high above the fountain cell the roadworks cone's middle stands, in stage units.
const cityConeRiseUnits = 120.0;

/// How half-wide the roadworks cone is, in stage units.
const cityConeHalfUnits = 22.0;

/// How big a token's head is, as a radius in stage units.
const cityTokenHeadUnits = 30.0;

/// The most roads that carry a band at once: one gradient fill each, so at most this many per tick.
const cityShimmerMaxRoads = 8;

/// Half the band's width, as a share of the road's length (tile 0's centre is 0, tile 4's is 1).
const cityShimmerHalfWidth = 0.35;

/// The band's strongest alpha, screen-blended in the road's light color. It is small enough that a built tile gains at
/// most 8 points of value and a road's channels stay at or below 235 at night with every lamp lit.
const cityShimmerPeakAlpha = 0.15;

/// Where the band of the road at [seat] is at clock time [seconds]: its center in road lengths, running from one band
/// half-width before the outer end to one after the Plaza end (so it enters and leaves fully off the road, and the wrap
/// from the far end back to the start is not seen). A road's period is 6 to 8 seconds and its phase follows its seat.
///
/// [lo] and [hi] are how far the built tiles reach along the travel line, in road lengths (a little under 0 and over 1,
/// as a tile is wider than the distance between centers).
({double center}) cityShimmerBand(double seconds, int seat, {double lo = 0, double hi = 1}) {
  final period = 6.0 + 0.25 * seat;
  final phase = (seat * 0.37) % 1;
  final u = (seconds / period + phase) % 1;
  return (center: lo - cityShimmerHalfWidth + u * (hi - lo + 2 * cityShimmerHalfWidth));
}

final class _ShimmerRoad {
  const _ShimmerRoad({
    required this.seat,
    required this.path,
    required this.from,
    required this.unit,
    required this.length,
    required this.lo,
    required this.hi,
    required this.light,
  });

  final int seat;
  final Path path;

  /// The first tile's centre, the unit direction the band travels on screen, and the road's length along it up to the
  /// fifth tile's centre.
  final Offset from;
  final Offset unit;
  final double length;

  /// How far the built tiles reach along that line, in road lengths.
  final double lo;
  final double hi;
  final Color light;
}

/// Paints one frame of the board's moving layer over the static map: [scene] on the stage that fits [layout].
final class CityOverlayPainter extends CustomPainter {
  /// Paints [scene] on the stage that fits [layout]'s size, in [look]'s colours and shape, as [paint] says
  /// (a frame with phone-size tiles shows no names).
  CityOverlayPainter({
    required this.layout,
    required this.scene,
    required this.look,
    CityPaintSpec paint = const CityPaintSpec(),
    this.colorOf,
    this.opening,
    this.plan,
    this.clock,
    this.themes,
    this.happySince = const {},
    this.daylight = false,
    this.builtImage,
    this.fadeFrom,
    this.fade = 1,
    this.showNames = true,
    this.tokenRise = const {},
    this.tokenGlide,
    this.scrim,
    this.newLook = false,
    this.pawns,
    this.nightMix,
    this.glow,
    this.glowMatrix,
  }) : spec = paint,
       super(repaint: clock);

  /// The glow field's image (the lit lamps' ground pools), drawn live once above the baked built layer and below the
  /// shimmer and the studs; null draws none. The map view owns the handle and keeps it alive while a painter holds it.
  final ui.Image? glow;

  /// The transform that places [glow] on the screen: the ground plane's transform scaled by one over the field's
  /// texels per tile. Null draws no glow.
  final Matrix4? glowMatrix;

  /// The Toy Pawn images while they are loaded; the characters are drawn from them (with New look on), else as code.
  final CityPawnSprites? pawns;

  /// How far the pawns have eased from the day set (0) to the night set (1); null follows [daylight].
  final double? nightMix;

  /// The New look switch: the road tiles are the v7 roads with curbs (city_v7_roads.dart), and the baked pattern layer
  /// is not drawn over them. Off (the default) paints the tiles as before the switch existed.
  final bool newLook;

  /// The baked pattern fills and edge lines of the built tiles of seated roads, one image of the layout's size. When it
  /// is there the built tiles' tops are covered by it and their studs are drawn over it; null paints the cream tiles.
  final ui.Image? builtImage;

  /// The baked image that [builtImage] replaces, while it fades in; null outside the fade. [fade] runs from 0 to 1: the
  /// old image is drawn at alpha 1 - [fade] and the new one at [fade].
  final ui.Image? fadeFrom;
  final double fade;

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

  /// Whether the district name pills are drawn (the Center Plaza's name is drawn only by the opening).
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

  /// The road theme of each seat; a seated road with a theme and a clock carries a soft color band along its built
  /// tiles. Null, or no clock, paints no band.
  final Map<int, CityRoadTheme?>? themes;

  /// The built tiles of each shimmering road, as one path each, made on first use: a painter's scene and layout never
  /// change, so a new built set or layout is a new painter.
  late final List<_ShimmerRoad> _shimmerRoads = _shimmerRoadsOn(layout.stage);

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
    // No map view draws the Plaza name: the opening's lit-road frames draw it themselves (city_opening_layer.dart).
    // A frame with phone-size tiles (city_map_view.dart's `phone`) draws no names; a larger one names the districts.
    if (showNames) paintCityNames(canvas, stage, look, phone: spec.phone, pixelRatio: spec.pixelRatio);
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
    final tiles = <({CityCell cell, bool built, int seat, Color? chosen, List<bool> open})>[];
    // A built road is a seated road, so the player whose token stands on it owns its studs.
    final ownerOf = {for (final token in scene.tokens.reversed) token.roadId: token.playerId};
    for (final road in scene.roads) {
      final cells = cityRoadCells[road.roadId];
      if (cells == null) continue;
      final built = road.isSeated ? road.builtTiles : 0;
      final owner = ownerOf[road.roadId];
      final chosen = owner == null ? null : colorOf?.call(owner);
      for (var i = 0; i < cityRoadTileCount; i++) {
        tiles.add((
          cell: cells[i],
          built: i < built,
          seat: road.seat,
          chosen: chosen,
          open: newLook ? cityV7OpenSides(cells, i) : const [],
        ));
      }
    }
    tiles.sort((a, b) => _depthOf(a.cell).compareTo(_depthOf(b.cell)));
    if (newLook) {
      // The v7 roads are flat; the baked pattern layer (the old look's tile tops) is left out. The new look draws no
      // glow (it keeps m17.17's unlit ground), whatever image the view passes.
      for (final tile in tiles) {
        paintCityV7RoadTile(
          canvas,
          stage,
          tile.cell,
          built: tile.built,
          daylight: daylight,
          open: tile.open,
          fill: tile.built ? tile.chosen ?? cityPlayerColour(tile.seat) : null,
        );
      }
      for (final tile in tiles) {
        if (tile.built) _paintStud(canvas, stage, tile.cell, tile.chosen ?? cityPlayerColour(tile.seat));
      }
      _paintShimmer(canvas);
      return;
    }
    final baked = builtImage;
    for (final tile in tiles) {
      paintCityTile(
        canvas,
        stage,
        tile.cell,
        look,
        built: tile.built,
        daylight: daylight,
        // With the baked layer the studs wait: they go over the pattern, below.
        stud: tile.built && baked == null ? tile.chosen ?? cityPlayerColour(tile.seat) : null,
      );
    }
    if (baked == null) {
      _paintGlow(canvas);
      _paintShimmer(canvas);
      return;
    }
    // One image for every built tile's pattern and edge, then the glow (once, never faded with either image), then
    // the owners' studs on top of it.
    final old = fadeFrom;
    if (old != null && fade < 1) {
      _drawBaked(canvas, old, 1 - fade);
      _drawBaked(canvas, baked, fade);
    } else {
      _drawBaked(canvas, baked, 1);
    }
    _paintGlow(canvas);
    _paintShimmer(canvas);
    for (final tile in tiles) {
      if (tile.built) _paintStud(canvas, stage, tile.cell, tile.chosen ?? cityPlayerColour(tile.seat));
    }
  }

  List<_ShimmerRoad> _shimmerRoadsOn(CityStage stage) {
    final roads = <_ShimmerRoad>[];
    for (final road in scene.roads) {
      final theme = themes?[road.seat];
      final cells = cityRoadCells[road.roadId];
      if (theme == null || cells == null || !road.isSeated || road.builtTiles <= 0) continue;
      final path = Path();
      for (var i = 0; i < math.min(road.builtTiles, cityRoadTileCount); i++) {
        final c = cells[i];
        path.addPolygon([
          stage.project(c.gx.toDouble(), c.gy.toDouble()),
          stage.project(c.gx + 1.0, c.gy.toDouble()),
          stage.project(c.gx + 1.0, c.gy + 1.0),
          stage.project(c.gx.toDouble(), c.gy + 1.0),
        ], true);
      }
      // A road turns, so a straight line from its first to its fifth tile would not order the tiles along the road.
      // The gradient runs along the sum of the road's two kinds of step instead: every step then moves forward on it.
      final centres = [for (var i = 0; i < cityRoadTileCount; i++) stage.centreOf(cells[i])];
      final kinds = <(int, int)>{};
      var heading = Offset.zero;
      for (var i = 1; i < cityRoadTileCount; i++) {
        final kind = (cells[i].gx - cells[i - 1].gx, cells[i].gy - cells[i - 1].gy);
        if (kinds.add(kind)) heading += centres[i] - centres[i - 1];
      }
      final unit = heading / heading.distance;
      final span = centres.last - centres.first;
      final length = span.dx * unit.dx + span.dy * unit.dy;
      // How far the built tiles reach along the line, in road lengths: the band travels from clear of that to clear of it.
      var lo = double.infinity;
      var hi = double.negativeInfinity;
      final bounds = path.getBounds();
      for (final corner in [bounds.topLeft, bounds.topRight, bounds.bottomLeft, bounds.bottomRight]) {
        final along = ((corner - centres.first).dx * unit.dx + (corner - centres.first).dy * unit.dy) / length;
        lo = math.min(lo, along);
        hi = math.max(hi, along);
      }
      roads.add(
        _ShimmerRoad(
          seat: road.seat,
          path: path,
          from: centres.first,
          unit: unit,
          length: length,
          lo: lo,
          hi: hi,
          light: theme.cream,
        ),
      );
      if (roads.length == cityShimmerMaxRoads) break;
    }
    return roads;
  }

  /// The soft band of each seated, themed road, over the baked built tiles. No clock: nothing is drawn.
  void _paintShimmer(Canvas canvas) {
    final now = clock?.value;
    if (now == null || themes == null) return;
    for (final road in _shimmerRoads) {
      final band = cityShimmerBand(now, road.seat, lo: road.lo, hi: road.hi);
      if (band.center + cityShimmerHalfWidth <= road.lo || band.center - cityShimmerHalfWidth >= road.hi) continue;
      // The gradient line runs from where the band's far edge starts to where it ends, so every stop is between 0 and 1.
      final first = road.lo - 2 * cityShimmerHalfWidth;
      final last = road.hi + 2 * cityShimmerHalfWidth;
      final start = road.from + road.unit * (road.length * first);
      final end = road.from + road.unit * (road.length * last);
      final stops = <double>[];
      final colors = <Color>[];
      for (var i = -4; i <= 4; i++) {
        final x = i.abs() / 4;
        final fall = 1 - x * x * (3 - 2 * x);
        stops.add((band.center + i / 4 * cityShimmerHalfWidth - first) / (last - first));
        colors.add(road.light.withValues(alpha: cityShimmerPeakAlpha * fall));
      }
      canvas.drawPath(
        road.path,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = ui.Gradient.linear(start, end, colors, stops),
      );
    }
  }

  /// The glow field through [glowMatrix], plain srcOver (the pools are premultiplied, so no screen blend).
  void _paintGlow(Canvas canvas) {
    final image = glow;
    final matrix = glowMatrix;
    if (image == null || matrix == null) return;
    canvas
      ..save()
      ..transform(matrix.storage)
      ..drawImage(image, Offset.zero, Paint()..filterQuality = FilterQuality.low)
      ..restore();
  }

  void _drawBaked(Canvas canvas, ui.Image image, double alpha) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & layout.size,
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)),
    );
  }

  /// A stud of [colour] on a built tile's centre, the same ellipse as the cream tile's own (city_tiles.dart).
  void _paintStud(Canvas canvas, CityStage stage, CityCell cell, Color colour) {
    final rect = Rect.fromCenter(
      center: stage.centreOf(cell),
      width: _studWidthUnits * stage.unit,
      height: _studHeightUnits * stage.unit,
    );
    toyShape(
      canvas,
      Path()..addOval(rect),
      colour,
      ToyShapeStyle(ink: look.colors.ink, outlineWidth: math.max(_studOutlineUnits * stage.unit, 1.0)),
      shade: look.shade,
    );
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
    final night = nightMix ?? (daylight ? 0.0 : 1.0);
    for (final entry in standing) {
      final moment = lookOf(entry.token);
      final foot =
          _footOf(stage, entry.token, entry.cell) - Offset(0, (tokenRise[entry.token.playerId] ?? 0) * headRadius);
      if (newLook && pawns != null && !entry.token.absent) _paintLanternPool(canvas, stage, foot, night);
      paintCityCharacter(
        canvas,
        foot: foot,
        headRadius: headRadius,
        seat: entry.token.seat,
        look: look,
        absent: entry.token.absent,
        pixelRatio: spec.pixelRatio,
        color: colorOf?.call(entry.token.playerId),
        face: moment.face,
        bob: moment.bob * headRadius,
        pawns: newLook ? pawns : null,
        nightMix: nightMix ?? (daylight ? 0.0 : 1.0),
        minHeadRadius: spec.minTokenDiameter / 2,
      );
    }
  }

  /// The night lantern pool under a present pawn: a warm radial gradient lying flat on the ground (an ellipse, half a tile
  /// wide), strongest at the foot and nothing at its edge, scaled by [night] (the dusk ease). Its peak alpha is under the
  /// pale-ground lift cap and the hue is clamped, so no byte passes 235. It is a paint shader made here, never a rebuild of
  /// the glow field, and it takes no part in the dusk cut-out.
  void _paintLanternPool(Canvas canvas, CityStage stage, Offset foot, double night) {
    final mix = night.clamp(0.0, 1.0);
    if (mix <= 0) return;
    final radius = 0.5 * stage.tileWidth;
    final hue = toyLightClamp(cityWarmWhiteLamp);
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(1, 0.5)
      ..drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, radius, [
            hue.withValues(alpha: cityLanternPoolAlpha * mix),
            hue.withValues(alpha: 0),
          ]),
      )
      ..restore();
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
      oldDelegate.newLook != newLook ||
      !identical(oldDelegate.pawns, pawns) ||
      oldDelegate.nightMix != nightMix ||
      !identical(oldDelegate.builtImage, builtImage) ||
      !identical(oldDelegate.fadeFrom, fadeFrom) ||
      !identical(oldDelegate.glow, glow) ||
      oldDelegate.glowMatrix != glowMatrix ||
      oldDelegate.fade != fade ||
      oldDelegate.showNames != showNames ||
      !identical(oldDelegate.clock, clock) ||
      !mapEquals(oldDelegate.themes, themes) ||
      !mapEquals(oldDelegate.happySince, happySince) ||
      !mapEquals(oldDelegate.tokenRise, tokenRise) ||
      oldDelegate.tokenGlide != tokenGlide ||
      oldDelegate.scrim != scrim ||
      _colorsChangedFrom(oldDelegate);
}
