/// The sky of the New look (City Rush look, batch 3 slice D), drawn first in the life layer, above the tint: four clouds that
/// drift slowly sideways and wrap within their band, the moon with its soft glow at night only, and about 30 small faint
/// stars at night. The clouds and the moon are images from [CityPropSprites], placed in screen space by the manifest: the
/// point where grid (0, 0, z0) projects plus (dx, dy) sprite pixels times the px-per-sprite-px factor of the house images.
/// The stars are code dots on a seeded spread of the sky area, and never inside the board's projected outline (nor just
/// above it, where a house or tree stands).
///
/// Nothing here covers a tile or a pawn. With no map clock (reduced motion) nothing drifts or twinkles.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_prop_sprites.dart';
import 'city_v7_palette.dart' show cityV7StarWhite;

/// How many stars the night sky has.
const cityStarCount = 30;

/// The seed of the star spread: the same sky every time.
const _starSeed = 20261215;

/// A cloud's band is this many tile widths wide, centred on its manifest place; it drifts across the band in
/// [cityCloudPeriod] seconds and starts again at the left end.
const cityCloudBandTiles = 2.0;
const cityCloudPeriod = 120.0;

/// A cloud fades in and out over this share of its trip, so the wrap at the band's end is never seen.
const _cloudFadeShare = 0.15;

/// The stars: radii in design px (scaled by the stage), and the alphas they twinkle below.
const _starTinyRadius = 0.9;
const _starSmallRadius = 1.7;
const _starTinyAlpha = 0.2;
const _starSmallAlpha = 0.32;
const _starTwinkleDepth = 0.45;
const _starTwinkleMin = 2.0;
const _starTwinkleSpread = 3.0;

/// A star is rejected when it, or a point this many tile widths below it (up to [_starClearBelow]), or one a few px aside,
/// falls inside the board's outline: a house or tree standing on the board's back edge rises above it.
const _starClearBelow = 1.5;
const _starClearAside = 4.0;

/// The clouds of [sprites]: the `sky` placements of the sprite `cloud`.
List<CityPropPlacement> cityCloudPlacements(CityPropSprites sprites) => [
  for (final placement in sprites.placements)
    if (placement.layer == 'sky' && placement.sprite == 'cloud') placement,
];

/// Where a `screen` sky [placement] sits: grid (0, 0, z0) projected, plus (dx, dy) sprite pixels times the factor.
Offset citySkyPoint(CityStage stage, CityPropSprites sprites, CityPropPlacement placement) =>
    stage.project(placement.gx, placement.gy, placement.z) +
    Offset(placement.dx, placement.dy) * _factor(stage, sprites);

double _factor(CityStage stage, CityPropSprites sprites) => stage.tileWidth / sprites.tilePx;

/// The band [placement] drifts in: a flat rectangle (zero height) at the cloud's height, as wide as [cityCloudBandTiles].
Rect cityCloudBand(CityStage stage, CityPropSprites sprites, CityPropPlacement placement) {
  final home = citySkyPoint(stage, sprites, placement);
  final half = cityCloudBandTiles * stage.tileWidth / 2;
  return Rect.fromLTRB(home.dx - half, home.dy, home.dx + half, home.dy);
}

/// Where cloud number [index] ([placement]) is at map-clock time [t], and how opaque (0 to 1): it crosses its band left to
/// right once every [cityCloudPeriod] seconds, each cloud on its own phase, and fades in and out at the band's ends. With
/// [moving] false it stands in the middle of its band, fully opaque.
({Offset pos, double alpha}) cityCloudPose(
  CityStage stage,
  CityPropSprites sprites,
  CityPropPlacement placement,
  int index, {
  required double t,
  required bool moving,
}) {
  final band = cityCloudBand(stage, sprites, placement);
  if (!moving) return (pos: band.center, alpha: 1.0);
  final run = toyFract(t / cityCloudPeriod + index * 0.37);
  final fade = math.min(1.0, math.min(run, 1 - run) / _cloudFadeShare);
  return (pos: Offset(band.left + band.width * run, band.top), alpha: fade);
}

/// One night star: where it is, its radius in px, its alpha when not dimmed by the twinkle, and its twinkle phase (0 to 1)
/// and period in seconds.
typedef CityStar = ({Offset pos, double radius, double alpha, double phase, double period});

/// The board's outline test: whether [p] is inside the diamond through the four outer corners of the grid on [stage].
bool _inOutline(CityStage stage, Offset p) {
  final top = stage.project(0, 0);
  final bottom = stage.project(cityGridSide.toDouble(), cityGridSide.toDouble());
  final right = stage.project(cityGridSide.toDouble(), 0);
  final left = stage.project(0, cityGridSide.toDouble());
  final centre = Offset((left.dx + right.dx) / 2, (top.dy + bottom.dy) / 2);
  final halfW = (right.dx - left.dx) / 2;
  final halfH = (bottom.dy - top.dy) / 2;
  return (p.dx - centre.dx).abs() / halfW + (p.dy - centre.dy).abs() / halfH <= 1;
}

bool _clearOfBoard(CityStage stage, Offset p) {
  final aside = _starClearAside * stage.unit;
  for (var k = 0; k <= 3; k++) {
    final down = Offset(0, _starClearBelow * stage.tileWidth * k / 3);
    for (final dx in [-aside, 0.0, aside]) {
      for (final dy in [-aside, 0.0, aside]) {
        if (_inOutline(stage, p + down + Offset(dx, dy))) return false;
      }
    }
  }
  return true;
}

/// The [cityStarCount] stars of [stage]'s sky: seeded, in the stage's rectangle (and on screen), never inside the board's
/// outline. The same stage always gives the same stars.
List<CityStar> cityStars(CityStage stage) {
  final key = (stage.origin, stage.unit, stage.size);
  if (_starsKey == key) return _starsCache;
  final stars = _buildStars(stage);
  _starsKey = key;
  return _starsCache = stars;
}

(Offset, double, Size)? _starsKey;
List<CityStar> _starsCache = const [];

List<CityStar> _buildStars(CityStage stage) {
  final area = stage.rect.intersect(Offset.zero & stage.size);
  final random = math.Random(_starSeed);
  final stars = <CityStar>[];
  for (var attempt = 0; attempt < 5000 && stars.length < cityStarCount; attempt++) {
    final pos = Offset(area.left + random.nextDouble() * area.width, area.top + random.nextDouble() * area.height);
    final small = random.nextInt(3) == 0;
    final phase = random.nextDouble();
    final period = _starTwinkleMin + random.nextDouble() * _starTwinkleSpread;
    if (!_clearOfBoard(stage, pos)) continue;
    stars.add((
      pos: pos,
      radius: (small ? _starSmallRadius : _starTinyRadius) * stage.unit,
      alpha: small ? _starSmallAlpha : _starTinyAlpha,
      phase: phase,
      period: period,
    ));
  }
  return stars;
}

/// Draws the night stars on [stage]: none by day, fading in with [nightMix] (0 day, 1 night). With [moving] false they do
/// not twinkle.
void paintCityStars(
  Canvas canvas,
  CityStage stage, {
  required double t,
  required double nightMix,
  required bool moving,
}) {
  final mix = nightMix.clamp(0.0, 1.0);
  if (mix <= 0) return;
  for (final star in cityStars(stage)) {
    final dim = moving
        ? 1 - _starTwinkleDepth * (0.5 + 0.5 * math.sin(2 * math.pi * (t / star.period + star.phase)))
        : 1.0;
    canvas.drawCircle(
      star.pos,
      star.radius,
      Paint()..color = cityV7StarWhite.withValues(alpha: star.alpha * dim * mix),
    );
  }
}

void _drawSky(
  Canvas canvas,
  CityStage stage,
  CityPropSprites sprites,
  CityPropPlacement placement,
  Offset pos,
  double alpha,
  double nightMix,
) {
  void draw(CityPropSprite? sprite, double opacity) {
    if (sprite == null || opacity <= 0) return;
    final scale = _factor(stage, sprites) * placement.scale;
    final image = sprite.image;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        pos.dx - sprite.anchor.dx * scale,
        pos.dy - sprite.anchor.dy * scale,
        image.width * scale,
        image.height * scale,
      ),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0)),
    );
  }

  if (nightMix < 1) draw(sprites.spriteFor(placement.sprite, daylight: true), alpha);
  if (nightMix > 0) draw(sprites.spriteFor(placement.sprite, daylight: false), alpha * nightMix);
}

/// The soft halo of the moon: its manifest colour (held to the light cap), [CityPropGlow.alpha] at the centre falling off
/// by [CityPropGlow.power] to nothing at the edge of a disc [CityPropGlow.diameterPx] wide (sprite px, times the factor and
/// the placement's scale), faded in with [nightMix].
void _drawGlow(
  Canvas canvas,
  CityStage stage,
  CityPropSprites sprites,
  CityPropPlacement moon,
  Offset pos,
  double nightMix,
) {
  final glow = moon.glow;
  if (glow == null || nightMix <= 0) return;
  final radius = glow.diameterPx * _factor(stage, sprites) * moon.scale / 2;
  final base = toyLightClamp(Color.fromARGB(255, glow.color[0], glow.color[1], glow.color[2]));
  const steps = 12;
  final colors = <Color>[];
  final stops = <double>[];
  for (var i = 0; i <= steps; i++) {
    final r = i / steps;
    colors.add(base.withValues(alpha: glow.alpha * math.pow(1 - r, glow.power).toDouble() * nightMix));
    stops.add(r);
  }
  canvas.drawCircle(pos, radius, Paint()..shader = Gradient.radial(pos, radius, colors, stops));
}

/// Draws the sky of [sprites] on [stage]: the stars, then the moon's glow and the moon, then the clouds. [nightMix] is 0 for
/// the day set, 1 for the night set, and between them the two cross (as in paintCityProp); the moon, its glow and the stars
/// show at night only. With [moving] false (no map clock: reduced motion) the clouds stand in their bands and nothing twinkles.
void paintCitySky(
  Canvas canvas,
  CityStage stage,
  CityPropSprites sprites, {
  required double t,
  required double nightMix,
  required bool moving,
}) {
  final mix = nightMix.clamp(0.0, 1.0);
  paintCityStars(canvas, stage, t: t, nightMix: mix, moving: moving);
  for (final placement in sprites.placements) {
    if (placement.layer != 'sky' || placement.sprite != 'moon' || !placement.nightOnly) continue;
    final pos = citySkyPoint(stage, sprites, placement);
    _drawGlow(canvas, stage, sprites, placement, pos, mix);
    if (mix > 0) _drawSky(canvas, stage, sprites, placement, pos, mix, 1);
  }
  final clouds = cityCloudPlacements(sprites);
  for (var i = 0; i < clouds.length; i++) {
    final pose = cityCloudPose(stage, sprites, clouds[i], i, t: t, moving: moving);
    _drawSky(canvas, stage, sprites, clouds[i], pose.pos, pose.alpha, mix);
  }
}
