/// Wind-Up Rally cars from sprites (new look): the heading pick, the draw order and the sprite keys.
///
/// The art has [RallySpriteSet.headings] headings (32 today; hNN is NN * 360 / headings degrees in tile space, the sense
/// of [rallyHeadingIndex]), a shadow, a body per colour, an accessory and a four-frame wind-up key. One tile width is [RallySpriteSet.tilePx] sprite pixels.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, ColorFilter, FilterQuality, Offset, Paint, Rect;

import 'package:toy_look/toy_look.dart' show ToyAccessory, ToyCharacter;

import '../sim/rally_view.dart';
import 'rally_art.dart';
import 'rally_stage.dart';

/// The sprite car's size against the art contract (one tile width is `tilePx` sprite pixels): the art is drawn this many
/// times larger so its alpha box is at least the code car's. It does not depend on `tilePx`, so denser art keeps it.
const rallySpriteCarScale = 2.9;

/// How many degrees past a heading's own half step the yaw may drift before the pick moves off it. The picked sprite is
/// turned on screen by [rallyCarSpriteTurn], so the band only stops flicker; it is small to keep that turn small.
const _holdBandDegrees = 2.0;

/// The nearest of [headings] equal headings to [yaw] radians (0 along +x in tile space, turning toward +y). With a
/// [previous] index, it stays until the yaw is more than half a step plus 2 degrees from that heading's centre, so a car
/// on the edge of two headings does not flicker.
int rallyCarHeading(double yaw, int headings, {int? previous}) {
  final step = 2 * math.pi / headings;
  if (previous != null) {
    var diff = (yaw - previous * step) % (2 * math.pi);
    if (diff > math.pi) diff -= 2 * math.pi;
    if (diff.abs() <= (180 / headings + _holdBandDegrees) * math.pi / 180) return previous;
  }
  return (yaw / step).round() % headings;
}

double _screenAngle(RallyStage stage, double yaw) {
  final d = stage.project(math.cos(yaw), math.sin(yaw)) - stage.project(0, 0);
  return math.atan2(d.dy, d.dx);
}

/// The turn in radians (clockwise on screen, folded into -pi to pi) that carries the baked sprite of heading [index] onto
/// the true [yaw]: the screen angle of [yaw] minus the screen angle of the heading's own direction, both after the
/// iso projection of [stage]. Drawing the sprite turned by this makes its nose point exactly along the true heading.
double rallyCarSpriteTurn(RallyStage stage, double yaw, int index, int headings) {
  var d = (_screenAngle(stage, yaw) - _screenAngle(stage, index * 2 * math.pi / headings)) % (2 * math.pi);
  if (d > math.pi) d -= 2 * math.pi;
  return d;
}

/// True when the wind-up key draws behind the body at heading [index] (the front faces the viewer): the same rule as the
/// code car's, and the manifest's `keyBehind` list (of 32 headings: 0 to 11 and 29 to 31).
bool rallyCarKeyBehind(int index, int headings) {
  final a = index * 2 * math.pi / headings;
  return math.cos(a) + math.sin(a) > 1e-6;
}

/// The key's frame, 0 to 3, for a spin phase of [angle] radians: four frames cover 60 degrees.
int rallyCarKeyFrame(double angle) => ((angle * 180 / math.pi) / 15).floor() % 4;

/// A computer car's 30% mix toward grey 0x9A, as a color filter matrix (rows R, G, B, A; offsets in 0 to 255 units).
const rallyCarCpuMatrix = <double>[
  0.7, 0, 0, 0, 46.2, //
  0, 0.7, 0, 0, 46.2, //
  0, 0, 0.7, 0, 46.2, //
  0, 0, 0, 1, 0, //
];

/// The six body colours' names in colour-slot order (the manifest's `colors`).
const _colourNames = ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow'];

String _hh(int index) => 'h${index.toString().padLeft(2, '0')}';

/// Draws the sprite car: shadow, the key when it is behind, body, accessory, then the key otherwise. Returns false and
/// draws nothing when [cars] lacks a sprite this car needs (the caller then draws the code car).
bool paintRallyCarSprites(
  Canvas canvas,
  RallyStage stage,
  RallySpriteSet cars,
  RallyCarView car, {
  required double yaw,
  required int colourSlot,
  required ToyAccessory accessory,
  required bool cpu,
  required double keyAngle,
  required double lift,
  required bool daylight,
  required double scale,
  Map<String, int>? headingHold,
}) {
  if (colourSlot < ToyCharacter.firstSlot || colourSlot > ToyCharacter.lastSlot) return false;
  final headings = cars.headings;
  final index = rallyCarHeading(yaw, headings, previous: headingHold?[car.id]);
  final hh = _hh(index);
  final colour = _colourNames[colourSlot - ToyCharacter.firstSlot];
  RallySprite? get(String key) => cars.spriteFor(key, daylight: daylight);
  final shadow = get('shadow_$hh');
  final body = get('body_${colour}_$hh');
  final acc = get(accessory == ToyAccessory.ears ? 'acc_ears_${colour}_$hh' : 'acc_${accessory.name}_$hh');
  final key = get('key_${hh}_f${rallyCarKeyFrame(keyAngle)}');
  if (shadow == null || body == null || acc == null || key == null) return false;
  headingHold?[car.id] = index;

  final k = stage.tileWidth / cars.tilePx * scale * rallySpriteCarScale;
  final ground = stage.project(car.x, car.y);
  final raised = stage.project(car.x, car.y, lift);
  void draw(RallySprite s, Offset at, {Paint? paint}) {
    final w = s.image.width.toDouble(), h = s.image.height.toDouble();
    canvas.drawImageRect(
      s.image,
      Rect.fromLTWH(0, 0, w, h),
      Rect.fromLTWH(at.dx - s.anchor.dx * k, at.dy - s.anchor.dy * k, w * k, h * k),
      paint ?? (Paint()..filterQuality = FilterQuality.low),
    );
  }

  final tinted = Paint()
    ..filterQuality = FilterQuality.low
    ..colorFilter = cpu ? const ColorFilter.matrix(rallyCarCpuMatrix) : null;
  final turn = rallyCarSpriteTurn(stage, yaw, index, headings);
  final keyBehind = rallyCarKeyBehind(index, headings);
  void turned(Offset pivot, void Function() paint) {
    canvas
      ..save()
      ..translate(pivot.dx, pivot.dy)
      ..rotate(turn)
      ..translate(-pivot.dx, -pivot.dy);
    paint();
    canvas.restore();
  }

  turned(ground, () => draw(shadow, ground));
  turned(raised, () {
    if (keyBehind) draw(key, raised);
    draw(body, raised, paint: tinted);
    draw(acc, raised, paint: tinted);
    if (!keyBehind) draw(key, raised);
  });
  return true;
}
