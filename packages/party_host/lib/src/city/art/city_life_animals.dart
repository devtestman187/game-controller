/// The fox and the two hens of the New look (City Rush look, batch 3 slice C), drawn in the life layer above the tint. They are
/// images from [CityPropSprites], placed by the manifest like the still props, and move a little in code: a hen pecks (a
/// short forward tilt about its anchor, every few seconds, one hen after the other) and the fox sways (a slow rotation of a
/// few degrees about its anchor). Every turn is about the anchor, so a creature never leaves its projected (gx, gy).
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart' show Matrix4;
import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_prop_layer.dart';
import 'city_prop_sprites.dart';

/// The sprite names this layer draws: the fox and the hens.
const cityAnimalSpriteNames = {'fox', 'hen'};

/// The fox sways at most this far (3 degrees, in radians) either side of upright.
const cityFoxMaxSwayAngle = 3 * math.pi / 180;

/// The shared breeze seed of the fox, and the period of its sway (6 to 8 s).
const _foxSeed = 91;
const _foxPeriodMin = 6.0;

/// A hen tilts forward at most this far (radians, about 20 degrees) at the bottom of a peck.
const cityHenMaxPeckAngle = 0.35;

/// A hen pecks once every [cityHenPeckPeriod] seconds, and a peck takes [cityHenPeckSeconds]. The second hen starts half a
/// period after the first, so the two never peck together.
const cityHenPeckPeriod = 3.6;
const cityHenPeckSeconds = 0.5;
const _henStagger = cityHenPeckPeriod / 2;

/// The fox's turn at map-clock time [t], in radians: a slow sine, 0 at t = 0, never past [cityFoxMaxSwayAngle].
double cityFoxAngle(double t) => cityFoxMaxSwayAngle * toyBreeze(t, _foxSeed, minPeriod: _foxPeriodMin);

/// The forward tilt of hen [index] at map-clock time [t], in radians: 0 between pecks, and a smooth dip to
/// [cityHenMaxPeckAngle] and back during one.
double cityHenPeckAngle(double t, int index) {
  final phase = (t + index * _henStagger) % cityHenPeckPeriod;
  if (phase >= cityHenPeckSeconds) return 0;
  return cityHenMaxPeckAngle * math.sin(math.pi * phase / cityHenPeckSeconds);
}

/// The matrix that turns the canvas by [angle] about the point [about]; [about] itself maps to itself.
Matrix4 cityTurnAbout(Offset about, double angle) => Matrix4.identity()
  ..translateByDouble(about.dx, about.dy, 0, 1)
  ..rotateZ(angle)
  ..translateByDouble(-about.dx, -about.dy, 0, 1);

/// Draws the fox and the hens of [sprites] on [stage]. [nightMix] is 0 for the day set, 1 for the night set, and between
/// them the two cross (as in [paintCityProp]). With [moving] false (no map clock: reduced motion, or the life switch off)
/// nothing turns.
void paintCityFoxAndHens(
  Canvas canvas,
  CityStage stage,
  CityPropSprites sprites, {
  required double t,
  required double nightMix,
  required bool moving,
}) {
  var hen = 0;
  for (final placement in sprites.placements) {
    if (placement.layer != null || !cityAnimalSpriteNames.contains(placement.sprite)) continue;
    final angle = !moving ? 0.0 : (placement.sprite == 'fox' ? cityFoxAngle(t) : cityHenPeckAngle(t, hen));
    if (placement.sprite == 'hen') hen++;
    canvas.save();
    if (angle != 0) {
      canvas.transform(cityTurnAbout(stage.project(placement.gx, placement.gy, placement.z), angle).storage);
    }
    paintCityProp(canvas, stage, sprites, placement, nightMix: nightMix);
    canvas.restore();
  }
}
