/// The Wind-Up Rally verge scenery: lamps, trees, flowers and hopping critters on the grass
/// beside the road. A placement list says what stands where; the painter draws it on a
/// [RallyStage]. The shapes are written here after City Rush's lamps, plants and critters;
/// this package keeps its own copy and imports nothing from the host app.
///
/// Path budget: the whole layer stays at or under 70 draws at normal detail (the loop A list
/// is 70: lamps 5 each, trees 3, bushes 2, critters 2, for 4 lamps, 8 trees, 11 bushes and 2
/// critters) and at or under 30 at low detail (30: lamps 3, trees 2, bushes 1; no glow, no lamp
/// centre, no outlines, no sway, no critters). Items flagged `lowDetail: false` are skipped at low.
///
/// Night glow (flowers, berries, trunk rim) is drawn by [paintRallyScenery] with `withGlow`, each item's glow right
/// after its own sprite, a lighting budget of its own ([rallyGlowBudget] draws at normal, none at low); the layer above keeps its 70 and 30. The halos
/// round the glowing parts are live accents drawn in the same calls, over the crowns.
///
/// Draw order: [paintRallyScenery] draws back to front by `tx + ty`. The caller draws the
/// track first, then scenery. Cars are drawn after the scenery, except scenery nearer the
/// viewer than a car (a larger `tx + ty`), which a viewer may paint after the cars: call
/// [paintRallyScenery] twice, once with `maxSum` and once with `minSum` set to the same value,
/// and every item is painted exactly once.
library;

import 'dart:math' as math;
import 'dart:ui'
    show
        BlendMode,
        Canvas,
        Color,
        FilterQuality,
        Gradient,
        Offset,
        Paint,
        PaintingStyle,
        Path,
        Rect,
        Shader,
        StrokeCap,
        StrokeJoin;

import 'package:toy_look/toy_look.dart';

import '../sim/rally_track.dart';
import 'rally_art.dart';
import 'rally_clay_scenery.dart';
import 'rally_detail.dart';
import 'rally_stage.dart';

/// What a piece of scenery is.
enum RallySceneryKind { lamp, tree, flower, critter }

/// One piece of scenery on tile ([tx], [ty]); [variant] picks its color and size.
class RallySceneryItem {
  const RallySceneryItem(this.kind, this.tx, this.ty, {this.variant = 0, this.lowDetail = true});

  final RallySceneryKind kind;
  final int tx;
  final int ty;
  final int variant;

  /// False when the item is left out at low detail (it still draws at normal detail).
  final bool lowDetail;

  /// The depth of the item's tile: bigger is nearer the viewer.
  int get sum => tx + ty;
}

const _lamp = RallySceneryKind.lamp;
const _tree = RallySceneryKind.tree;
const _flower = RallySceneryKind.flower;
const _critter = RallySceneryKind.critter;

/// The authored verge for loop A: 25 items (4 lamps, 8 trees, 11 bushes, 2 critters), all on grass
/// beside the road, each at least [rallySceneryClearTiles] past the road's edge and at least half a
/// tile in from the board's rim. The infield of the S-bend holds 8 bushes; the outer ring the rest.
/// The items flagged `lowDetail: false` are the infield additions, which low detail leaves out.
const _authored = <RallySceneryItem>[
  RallySceneryItem(_lamp, 3, 6),
  RallySceneryItem(_lamp, 9, 5),
  RallySceneryItem(_lamp, 6, 9),
  RallySceneryItem(_lamp, 7, 8, lowDetail: false),
  // Infield trees, then outer-ring trees.
  RallySceneryItem(_tree, 5, 6, variant: 2),
  RallySceneryItem(_tree, 7, 6),
  RallySceneryItem(_tree, 5, 4, variant: 1),
  RallySceneryItem(_tree, 5, 8, lowDetail: false),
  RallySceneryItem(_tree, 9, 1, variant: 1),
  RallySceneryItem(_tree, 12, 2),
  RallySceneryItem(_tree, 11, 12, variant: 2),
  RallySceneryItem(_tree, 2, 12, variant: 1),
  // Infield bushes, then outer-ring bushes.
  RallySceneryItem(_flower, 4, 4),
  RallySceneryItem(_flower, 4, 7, variant: 1),
  RallySceneryItem(_flower, 8, 6, variant: 2),
  RallySceneryItem(_flower, 6, 7, variant: 2),
  RallySceneryItem(_flower, 4, 6, variant: 1, lowDetail: false),
  RallySceneryItem(_flower, 6, 5, lowDetail: false),
  RallySceneryItem(_flower, 8, 7, variant: 1, lowDetail: false),
  RallySceneryItem(_flower, 4, 8, variant: 2, lowDetail: false),
  RallySceneryItem(_flower, 12, 11, variant: 1),
  RallySceneryItem(_flower, 1, 11),
  RallySceneryItem(_flower, 11, 1, variant: 1),
  RallySceneryItem(_critter, 5, 5),
  RallySceneryItem(_critter, 10, 11, variant: 2),
];

/// How far past the road's edge, in tiles, scenery stands.
const rallySceneryClearTiles = 0.3;

/// The scenery for [track]: the authored list without the tiles that are road, within
/// [rallySceneryClearTiles] of the road's edge, or off the board. The same list on every call.
List<RallySceneryItem> rallyScenery(RallyTrack track) {
  final road = {for (final t in track.roadCells) (t.x, t.y)};
  final clear = track.roadWidth / 2 + rallySceneryClearTiles;
  return List.unmodifiable([
    for (final i in _authored)
      if (i.tx >= 0 &&
          i.ty >= 0 &&
          i.tx < track.boardSize &&
          i.ty < track.boardSize &&
          !road.contains((i.tx, i.ty)) &&
          track.distanceToCenterline(i.tx + 0.5, i.ty + 0.5) >= clear)
        i,
  ]);
}

/// [items] sorted back to front: by `tx + ty`, then `tx`, then kind.
List<RallySceneryItem> rallySceneryOrder(List<RallySceneryItem> items) {
  final sorted = [...items];
  sorted.sort((a, b) {
    final bySum = a.sum.compareTo(b.sum);
    if (bySum != 0) return bySum;
    final byX = a.tx.compareTo(b.tx);
    return byX != 0 ? byX : a.kind.index.compareTo(b.kind.index);
  });
  return sorted;
}

/// The City prop keys the trees take under the new look, by the tree's index among the trees of the list.
const rallyTreeSpriteKeys = ['pine_light', 'ball_dark', 'pine_dark', 'ball_light'];

/// The City prop keys the bushes (kind flower) take, by the bush's index among the bushes of the list.
const rallyBushSpriteKeys = [
  'bush_light',
  'bush_dark',
  'flower_pink',
  'flower_yellow',
  'flower_white',
  'flower_lavender',
];

/// The City prop key of the sprite for each item of [items] (same order) under the new look, or null where the item keeps
/// today's code drawing. The rule: lamps are `lamp`; trees, then bushes, cycle through [rallyTreeSpriteKeys] and
/// [rallyBushSpriteKeys] by the item's index among its kind in [items] (so the authored order fixes it); critter variant
/// 0 is `hen`, variant 2 is `fox`, variant 1 has no sprite (null).
List<String?> rallySceneryKeys(List<RallySceneryItem> items) {
  final seen = <RallySceneryKind, int>{};
  return [
    for (final item in items)
      switch (item.kind) {
        RallySceneryKind.lamp => 'lamp',
        RallySceneryKind.tree =>
          rallyTreeSpriteKeys[(seen[item.kind] = (seen[item.kind] ?? -1) + 1) % rallyTreeSpriteKeys.length],
        RallySceneryKind.flower =>
          rallyBushSpriteKeys[(seen[item.kind] = (seen[item.kind] ?? -1) + 1) % rallyBushSpriteKeys.length],
        RallySceneryKind.critter => switch (item.variant) {
          0 => 'hen',
          2 => 'fox',
          _ => null,
        },
      },
  ];
}

/// Draws [sprite] with its anchor on [foot]; one tile width of the board is the art's [tilePx] pixels.
void _paintSprite(Canvas canvas, Offset foot, RallySprite sprite, double tileWidth, int tilePx) {
  final k = tileWidth / tilePx;
  final w = sprite.image.width.toDouble();
  final h = sprite.image.height.toDouble();
  canvas.drawImageRect(
    sprite.image,
    Rect.fromLTWH(0, 0, w, h),
    Rect.fromLTWH(foot.dx - sprite.anchor.dx * k, foot.dy - sprite.anchor.dy * k, w * k, h * k),
    Paint()..filterQuality = FilterQuality.low,
  );
}

/// The sway of the tree seeded [seed] at clock [time], from -1 to 1: the kit's tree sway ([toyTreeSway]) as a unitless
/// scalar. It is 0 at t = 0.
double rallyTreeSway(double time, int seed) => toyTreeSway(time, seed).dx / toyTreeSwayUnits;

/// The lamp glow at clock [time]: its diameter in tiles and the opacity at its centre. A
/// 5 percent flicker around a steady size, from the kit's lamp flicker ([toyLampFlicker]).
({double diameterTiles, double alpha}) rallyLampGlow(double time, int seed) {
  final flicker = toyLampFlicker(time, seed);
  return (diameterTiles: _glowTiles * (1 + 0.05 * flicker), alpha: 0.4 + 0.04 * flicker);
}

const _glowTiles = 0.5;
const _poleHeight = 0.5;

/// Where the City lamp sprite's head is, in tiles above its foot: City's new look puts the lamp head (and its glow) 0.4
/// tile up (city_life_lamps.dart, `_poleHeightTiles`). The code lamp's pole is taller ([_poleHeight]) and is unchanged.
const _lampHeadTiles = 0.4;
const _poleWidthTiles = 0.04;
const _headRadiusTiles = 0.085;
const _centreRadiusTiles = 0.045;

/// Draws [items] on [canvas] back to front. Only items with `minSum <= tx + ty < maxSum` are
/// drawn (a null bound is open), so a viewer can split the layer around the cars. At
/// [RallyDetail.low] there is no sway, no glow and no critters. [time] is the clock in seconds. With [daylight] the lamps
/// are unlit (no pool of glow, no gold centre), the trees take City's day trunk, leaves and flowers, and no halo is
/// drawn (lighting standard T2).
void paintRallyScenery(
  Canvas canvas,
  RallyStage stage,
  List<RallySceneryItem> items, {
  double time = 0,
  RallyDetail detail = RallyDetail.normal,
  double? minSum,
  double? maxSum,
  bool withGlow = false,
  bool daylight = false,
  RallyArt? art,
  RallyClayScenery? clay,
}) {
  final normal = detail == RallyDetail.normal;
  Map<RallySceneryItem, String?>? keys;
  if (art != null || clay != null) {
    final list = rallySceneryKeys(items);
    keys = Map.identity();
    for (var i = 0; i < items.length; i++) {
      keys[items[i]] = list[i];
    }
  }
  for (final item in rallySceneryOrder(items)) {
    if (minSum != null && item.sum < minSum) continue;
    if (maxSum != null && item.sum >= maxSum) continue;
    if (!normal && !item.lowDetail) continue;
    final seed = item.tx * 31 + item.ty * 7 + item.variant;
    final sway = normal ? rallyTreeSway(time, seed) : 0.0;
    final key = keys?[item];
    if (clay != null && key != null && (item.kind == _tree || item.kind == _flower)) {
      // The clay look (new look only): the plant is its cached clay picture; it carries its own flowers and berries.
      clay.paint(canvas, stage, key, _foot(stage, item), daylight: daylight, sway: sway);
      continue;
    }
    if (clay != null && key != null && (item.kind == _lamp || item.kind == _critter)) {
      // Clay lamp, hen and fox: the cached picture (the hop only moves where it is drawn). Critters are left out at low
      // detail, as today; the lamp's night halo is today's, centred on the lamp head.
      if (normal || item.kind != _critter) {
        final hop = item.kind == _critter ? math.sin(2 * math.pi * time / 1.4 + seed).abs() * 0.12 : 0.0;
        clay.paint(canvas, stage, key, _foot(stage, item, hop), daylight: daylight);
      }
      if (withGlow && normal) _paintGlow(canvas, stage, item, time, daylight, sprited: true, seed: seed);
      continue;
    }
    final sprite = key == null || art == null ? null : art.scenery.spriteFor(key, daylight: daylight);
    if (sprite != null) {
      // Under the new look the City prop sprite stands on the item's ground point (shadows are baked into it).
      final hop = item.kind == RallySceneryKind.critter ? math.sin(2 * math.pi * time / 1.4 + seed).abs() * 0.12 : 0.0;
      // Critters are left out at low detail, as today.
      if (normal || item.kind != RallySceneryKind.critter) {
        _paintSprite(canvas, _foot(stage, item, hop), sprite, stage.tileWidth, art!.scenery.tilePx);
      }
      if (withGlow && normal) _paintGlow(canvas, stage, item, time, daylight, sprited: true, seed: seed);
      continue;
    }
    switch (item.kind) {
      case RallySceneryKind.lamp:
        _paintLamp(canvas, stage, item, normal && !daylight ? rallyLampGlow(time, seed) : null);
      case RallySceneryKind.tree:
        _paintTree(canvas, stage, item, sway, normal, daylight);
      case RallySceneryKind.flower:
        _paintBush(canvas, stage, item, normal);
      case RallySceneryKind.critter:
        if (normal) _paintCritter(canvas, stage, item, time, seed);
    }
    // The item's own glow goes right after its sprite, so a nearer item's sprite drawn later covers it.
    if (withGlow && normal) _paintGlow(canvas, stage, item, time, daylight);
  }
}

/// The night glow of the flowers and berries (City Rush's night set): pink, cyan, gold and violet.
const rallyGlowColors = ToyLight.flowersNight;

/// The most draws [paintRallySceneryGlow] makes for the authored verge at normal detail (none at low): per tree one
/// trunk rim and four flowers, per bush three berries, each flower or berry and its halo in one draw. 8 trees and
/// 11 bushes: 8 * 5 + 11 * 3 = 73 (it was 52 when a bush's berries were one path and the halos were baked).
const rallyGlowBudget = 73;

/// How much of the room to the crown's or dome's edge a halo takes: a hair under all of it, so it never touches.
const _haloFit = 0.97;

/// The most any color channel of a glow reaches, as in the lighting standard's pool caps.
const _glowChannelCap = 235;

/// One glowing flower or berry: its centre, its radius, how far its halo reaches (both in pixels) and its color.
/// The halo lies inside the tree's crown or the bush's dome.
typedef RallyGlowSpot = ({Offset at, double radius, double halo, Color color});

/// Where a tree's four flowers sit on its crown, in crown radii from the crown centre. Each halo reaches the crown's
/// edge and no further, so the four are close to the middle where they overlap, and strongest wins.
const _treeFlowerOffsets = [Offset(-0.45, -0.3), Offset(0.35, -0.5), Offset(0.5, 0.25), Offset(-0.25, 0.5)];
const _treeFlowerTiles = 0.03;

/// Where a bush's three berries sit, in dome widths from the foot (inside the half dome).
const _bushBerryOffsets = [Offset(-0.2, -0.2), Offset(0.05, -0.28), Offset(0.22, -0.17)];
const _berryTiles = 0.025;

/// The sun-side trunk rim: its shift left of the post in tiles and its color (City Rush's trunk rim).
const _rimShiftTiles = 0.03;
const _rimColor = Color(0xFFC58A5A);

/// The tree's crown centre and radius with its lean [sway].
(Offset, double) _treeCrown(RallyStage stage, RallySceneryItem item, double sway) {
  final tile = stage.tileWidth;
  final size = 1 + 0.12 * (item.variant % 3);
  return (_foot(stage, item, 0.62 * size) + Offset(sway * 0.03 * tile, 0), 0.2 * size * tile);
}

/// The glowing spots of the tree or bush [item] with its crown swayed by [sway] (-1 to 1); none for other kinds. With
/// [daylight] the spots take City's day flower colors (the halo size stays; the day board draws no halo).
List<RallyGlowSpot> rallyGlowSpots(RallyStage stage, RallySceneryItem item, {double sway = 0, bool daylight = false}) {
  final tile = stage.tileWidth;
  final colors = daylight ? ToyLight.flowersDay : rallyGlowColors;
  switch (item.kind) {
    case RallySceneryKind.tree:
      final (centre, r) = _treeCrown(stage, item, sway);
      final first = (item.tx + item.ty) % colors.length;
      return [
        for (var k = 0; k < _treeFlowerOffsets.length; k++)
          (
            at: centre + _treeFlowerOffsets[k] * r,
            radius: _treeFlowerTiles * tile,
            // The largest circle round the flower that stays inside the crown circle.
            halo: _haloFit * r * (1 - _treeFlowerOffsets[k].distance),
            color: colors[(first + k) % colors.length],
          ),
      ];
    case RallySceneryKind.flower:
      final foot = _foot(stage, item);
      final w = (0.34 + 0.04 * (item.variant % 3)) * tile;
      final color = colors[(item.tx + item.ty) % colors.length];
      return [
        for (final o in _bushBerryOffsets)
          (
            at: foot + o * w,
            radius: _berryTiles * tile,
            // The largest circle round the berry that stays inside the dome's box (w wide, 0.45 w tall).
            halo: _haloFit * math.min(math.min(0.5 + o.dx, 0.5 - o.dx), math.min(0.45 + o.dy, -o.dy)) * w,
            color: color,
          ),
      ];
    case RallySceneryKind.lamp:
    case RallySceneryKind.critter:
      return const [];
  }
}

/// Draws the night glow of [items]: a sun-side rim on each trunk, glowing flowers on each crown and berries on
/// each bush, in the same depth window as [paintRallyScenery] and meant to follow it. Normal detail only.
/// Each flower or berry and its halo are one circle draw (lighten blend over the crown, so overlapping halos never add
/// up: the strongest wins), plus one rim line for a tree: at most [rallyGlowBudget] draws on the authored verge.
/// [time] is the same clock as the scenery's, so a calm board pins both.
void paintRallySceneryGlow(
  Canvas canvas,
  RallyStage stage,
  List<RallySceneryItem> items, {
  double time = 0,
  RallyDetail detail = RallyDetail.normal,
  double? minSum,
  double? maxSum,
  bool daylight = false,
}) {
  if (detail != RallyDetail.normal) return;
  for (final item in rallySceneryOrder(items)) {
    if (minSum != null && item.sum < minSum) continue;
    if (maxSum != null && item.sum >= maxSum) continue;
    _paintGlow(canvas, stage, item, time, daylight);
  }
}

/// The glow of one tree or bush [item] at clock [time]: the trunk rim and the lit spots. Other kinds draw nothing. By
/// [daylight] the spots are plain day flowers and berries, one small circle each, and there is no halo.
///
/// With [sprited] the item was drawn from its City prop sprite, which carries its own trunk, flowers and berries: no
/// trunk rim, flowers, berries or halos are drawn on a tree or bush, and a lamp gets its night halo centred on
/// the sprite's lamp head ([_lampHeadTiles] above the foot, as City's new look places it). [seed] is the item's flicker seed.
void _paintGlow(
  Canvas canvas,
  RallyStage stage,
  RallySceneryItem item,
  double time,
  bool daylight, {
  bool sprited = false,
  int seed = 0,
}) {
  if (sprited && item.kind == RallySceneryKind.lamp) {
    if (daylight) return;
    final glow = rallyLampGlow(time, seed);
    final head = _foot(stage, item, _lampHeadTiles);
    final radius = glow.diameterTiles * stage.tileWidth / 2;
    final gold = toyLightClamp(CityPalette.gold);
    canvas.drawCircle(
      head,
      radius,
      Paint()..shader = Gradient.radial(head, radius, [gold.withValues(alpha: glow.alpha), gold.withValues(alpha: 0)]),
    );
    return;
  }
  if (item.kind != RallySceneryKind.tree && item.kind != RallySceneryKind.flower) return;
  // A sprited tree or bush is its whole sprite: no trunk rim, no flowers, no berries, no halos.
  if (sprited) return;
  final tile = stage.tileWidth;
  final sway = rallyTreeSway(time, item.tx * 31 + item.ty * 7 + item.variant);
  final spots = rallyGlowSpots(stage, item, sway: sway, daylight: daylight);
  if (item.kind == RallySceneryKind.tree) {
    final (centre, _) = _treeCrown(stage, item, sway);
    final rim = Offset(-_rimShiftTiles * tile, 0);
    canvas.drawLine(
      _foot(stage, item) + rim,
      centre + rim,
      Paint()
        ..color = _rimColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(0.02 * tile, 1),
    );
  }
  for (final s in spots) {
    if (daylight) {
      canvas.drawCircle(s.at, s.radius, Paint()..color = s.color);
      continue;
    }
    canvas
      ..save()
      ..translate(s.at.dx, s.at.dy)
      ..drawCircle(
        Offset.zero,
        s.halo,
        Paint()
          ..color = s.color
          ..shader = _glowShader(s)
          ..blendMode = BlendMode.lighten,
      )
      ..restore();
  }
}

/// The radial gradients of the glow, one for each color and halo size, built once and reused every frame.
final _glowShaders = <(int, int), Shader>{};

/// The gradient of [spot], centred on the origin: the flower's color out to its radius, then fading to black at the
/// halo's edge. It is opaque, so the lighten blend takes the stronger of it and the crown in each channel and black
/// leaves the crown as it is. No channel passes [_glowChannelCap].
Shader _glowShader(RallyGlowSpot spot) {
  final key = (spot.color.toARGB32(), (spot.halo * 100).round());
  final cached = _glowShaders[key];
  if (cached != null) return cached;
  // Clear without disposing: a shader may already be attached to draws recorded earlier in this frame.
  if (_glowShaders.length >= 64) _glowShaders.clear();
  int cap(double v) => math.min((v * 255).round(), _glowChannelCap);
  Color shade(double k) => Color.fromARGB(
    255,
    (cap(spot.color.r) * k).round(),
    (cap(spot.color.g) * k).round(),
    (cap(spot.color.b) * k).round(),
  );
  final core = spot.radius / spot.halo;
  final shader = Gradient.radial(
    Offset.zero,
    spot.halo,
    [shade(1), shade(1), shade(0.9), shade(0.6), shade(0)],
    [0, core, math.max(core + 0.1, 0.5), 0.8, 1],
  );
  return _glowShaders[key] = shader;
}

Offset _foot(RallyStage stage, RallySceneryItem i, [double height = 0]) =>
    stage.project(i.tx + 0.5, i.ty + 0.5, height);

void _paintLamp(Canvas canvas, RallyStage stage, RallySceneryItem item, ({double diameterTiles, double alpha})? glow) {
  final tile = stage.tileWidth;
  final base = _foot(stage, item);
  final head = _foot(stage, item, _poleHeight);
  if (glow != null) {
    final radius = glow.diameterTiles * tile / 2;
    canvas.drawCircle(
      head,
      radius,
      Paint()
        ..shader = Gradient.radial(head, radius, [
          CityPalette.gold.withValues(alpha: glow.alpha),
          CityPalette.gold.withValues(alpha: 0),
        ]),
    );
  }
  canvas.drawLine(
    base,
    head,
    Paint()
      ..color = CityPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(_poleWidthTiles * tile, 1),
  );
  // A cream head with an ink ring and, lit, a gold centre (City Rush's lamp head).
  final headCentre = Offset(head.dx, head.dy);
  canvas.drawCircle(headCentre, _headRadiusTiles * tile, Paint()..color = CityPalette.paper);
  canvas.drawCircle(
    headCentre,
    _headRadiusTiles * tile,
    Paint()
      ..color = CityPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.02 * tile, 1),
  );
  if (glow != null) {
    canvas.drawCircle(headCentre, _centreRadiusTiles * tile, Paint()..color = CityPalette.gold);
  }
}

/// Crown colors by variant: City Rush's leafy green, a deeper green and a warm yellow-green.
final _crowns = [
  CityPalette.good,
  cityDarken(CityPalette.good, 0.2),
  cityMix(CityPalette.good, CityPalette.gold, 0.35),
];

/// A round ball crown on a dark post, as City Rush's trees: a dark ink post, a green circle, and at normal
/// detail an ink outline round the crown.
void _paintTree(Canvas canvas, RallyStage stage, RallySceneryItem item, double sway, bool outline, bool daylight) {
  final tile = stage.tileWidth;
  final base = _foot(stage, item);
  final size = 1 + 0.12 * (item.variant % 3);
  final lean = sway * 0.03 * tile;
  final centre = _foot(stage, item, 0.62 * size) + Offset(lean, 0);
  final r = 0.2 * size * tile;
  canvas.drawLine(
    base,
    centre,
    Paint()
      ..color = CityPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.05 * tile, 1.5),
  );
  // By day the post is City's wood over its ink edge, and the crown City's day leaves.
  if (daylight) {
    canvas.drawLine(
      base,
      centre,
      Paint()
        ..color = ToyLight.trunkDay
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(0.03 * tile, 1),
    );
  }
  final crown = daylight
      ? ToyLight.leavesDay[item.variant % ToyLight.leavesDay.length]
      : _crowns[item.variant % _crowns.length];
  canvas.drawCircle(centre, r, Paint()..color = crown);
  if (outline) {
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..color = CityPalette.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.025 * tile, 1),
    );
  }
}

/// Bush colors by variant: the green of the trees and a deeper one.
final _bushes = [CityPalette.good, cityDarken(CityPalette.good, 0.15), cityDarken(CityPalette.good, 0.3)];

/// A green half dome on the grass (the "flower" kind is the verge's bush): a flat bottom on the ground and, at
/// normal detail, an ink outline.
void _paintBush(Canvas canvas, RallyStage stage, RallySceneryItem item, bool outline) {
  final tile = stage.tileWidth;
  final foot = _foot(stage, item);
  final w = (0.34 + 0.04 * (item.variant % 3)) * tile;
  final dome = Path()
    ..addArc(Rect.fromCenter(center: foot, width: w, height: w * 0.9), math.pi, math.pi)
    ..close();
  canvas.drawPath(dome, Paint()..color = _bushes[item.variant % _bushes.length]);
  if (outline) {
    canvas.drawPath(
      dome,
      Paint()
        ..color = CityPalette.ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = math.max(0.025 * tile, 1),
    );
  }
}

/// A small round critter that hops: a body and ears in one path, and an eye.
void _paintCritter(Canvas canvas, RallyStage stage, RallySceneryItem item, double time, int seed) {
  final tile = stage.tileWidth;
  final hop = math.sin(2 * math.pi * time / 1.4 + seed).abs() * 0.12;
  final body = _foot(stage, item, 0.07 + hop);
  final r = 0.07 * tile;
  final path = Path()
    ..addOval(Rect.fromCircle(center: body, radius: r))
    ..addOval(Rect.fromCircle(center: body + Offset(-r * 0.5, -r * 1.2), radius: r * 0.3))
    ..addOval(Rect.fromCircle(center: body + Offset(r * 0.5, -r * 1.2), radius: r * 0.3));
  canvas.drawPath(path, Paint()..color = CityPalette.paper);
  canvas.drawCircle(body + Offset(r * 0.35, -r * 0.2), r * 0.18, Paint()..color = CityPalette.ink);
}
