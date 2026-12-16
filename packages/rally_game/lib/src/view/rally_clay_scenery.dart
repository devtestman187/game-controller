/// The clay Rally scenery cache (new look, S3a): trees (pine and ball, light and dark), bushes and flowers in four
/// colors, each drawn once as a clay picture of ellipsoids and then drawn as one image per item every frame.
///
/// The pictures are keyed by (plant, light, board unit, device pixel ratio) and built with `Picture.toImageSync`, one
/// per plant when it is first needed. When the light, the board unit or the pixel ratio changes, every old picture is
/// disposed before the new ones are built, so a size or day/night change never leaves images behind. Sway is a shear
/// of the drawn image about its foot (a transform, nothing is rebuilt); the ground shadows stay with
/// `paintRallyTreeShadows`, which is today's code. Each plant is one image draw at any detail level.
library;

import 'dart:typed_data';
import 'dart:ui' show Canvas, Color, FilterQuality, Image, Offset, Paint, PictureRecorder, Rect;

import 'package:toy_look/toy_look.dart';

import 'rally_stage.dart';

/// The keys the cache can draw (the City prop keys of the trees, bushes and flowers, then the lamp, hen and fox).
const rallyClayPlantKeys = [
  'lamp',
  'hen',
  'fox',
  'pine_light',
  'pine_dark',
  'ball_light',
  'ball_dark',
  'bush_light',
  'bush_dark',
  'flower_pink',
  'flower_yellow',
  'flower_white',
  'flower_lavender',
];

/// One built picture: the [image] (pixels at the cache's device pixel ratio) and where the plant's foot lies in it, in
/// logical pixels.
class RallyClayPlant {
  const RallyClayPlant(this.image, this.anchor);
  final Image image;
  final Offset anchor;
}

const _trunk = Color(0xFF8A5A3A);
const _leafLight = Color(0xFF66C46C);
const _leafDark = Color(0xFF2F9158);
const _bushLight = Color(0xFF5BBE6A);
const _bushDark = Color(0xFF2A8A52);

const _flowerColors = {
  'flower_pink': Color(0xFFFF7FB0),
  'flower_yellow': Color(0xFFFFD84A),
  'flower_white': Color(0xFFFFF6EA),
  'flower_lavender': Color(0xFFB79BFF),
};

/// One ellipsoid of a plant, around the foot: center (x, y on the ground, z up) and radii, in true tiles.
class _Blob {
  const _Blob(this.x, this.y, this.z, this.rx, this.ry, this.rz, this.color);
  final double x, y, z, rx, ry, rz;
  final Color color;
}

const _cream = Color(0xFFFFF6EA);
const _orange = Color(0xFFE8803A);
const _ink = Color(0xFF3A2A22);

/// The keys of the clay item pictures (S4): the four items that are one upright picture each. They stand on the same
/// cache as the plants; the pad, puddle and warning stripe lie flat on the road and are drawn live.
const rallyClayItemKeys = ['bolt', 'shield', 'cone', 'rabbit'];

/// A blob of a picture that faces the viewer, placed by its screen offset: [sx] tiles right of the foot and [sy] tiles
/// up (screen tile units, as the flat item code uses). Along the screen's right (x up by [sx], y down by [sx]).
_Blob _billboard(double sx, double sy, double r, Color color, {double rz = 0}) =>
    _Blob(sx, -sx, sy / ClayView.heightFactor, r, r, rz == 0 ? r : rz, color);

/// The bolt: a zigzag of overlapping gold beads on a plane that faces the viewer, 0.3 tile up on the screen.
List<_Blob> _boltBlobs() {
  const zig = [Offset(0.05, 0.28), Offset(-0.03, 0.04), Offset(0.07, 0.03), Offset(-0.05, -0.28)];
  final out = <_Blob>[];
  for (var i = 0; i + 1 < zig.length; i++) {
    final a = zig[i], b = zig[i + 1];
    final steps = ((b - a).distance / 0.045).ceil();
    for (var s = 0; s <= steps; s++) {
      final p = Offset.lerp(a, b, s / steps)!;
      out.add(_billboard(p.dx, 0.3 + p.dy, 0.058, CityPalette.gold));
    }
  }
  return out;
}

List<_Blob> _blobsFor(String key, {bool daylight = true}) {
  const flowerSpots = [(-0.02, -0.06, 0.25), (-0.11, 0.05, 0.2), (0.1, 0.07, 0.19)];
  switch (key) {
    case 'bolt':
      return _boltBlobs();
    case 'shield':
      return [
        // A badge: a broad top over a narrower point, the shine on the top left.
        const _Blob(0, 0, 0.3 / ClayView.heightFactor - 0.17, 0.09, 0.09, 0.16, CityPalette.sky),
        const _Blob(0, 0, 0.3 / ClayView.heightFactor + 0.06, 0.17, 0.17, 0.19, CityPalette.sky),
        const _Blob(0.04, 0.15, 0.3 / ClayView.heightFactor + 0.1, 0.04, 0.04, 0.05, CityPalette.paper),
      ];
    case 'cone':
      return const [
        _Blob(0, 0, 0.03, 0.17, 0.17, 0.03, CityPalette.woodDark),
        _Blob(0, 0, 0.13, 0.15, 0.15, 0.13, CityPalette.warn),
        _Blob(0, 0, 0.3, 0.11, 0.11, 0.12, CityPalette.warn),
        _Blob(0, 0, 0.23, 0.13, 0.13, 0.035, CityPalette.paper),
        _Blob(0, 0, 0.46, 0.065, 0.065, 0.11, CityPalette.warn),
        _Blob(0, 0, 0.55, 0.03, 0.03, 0.04, CityPalette.warn),
      ];
    case 'rabbit':
      return [
        const _Blob(0, 0, 0.22, 0.19, 0.19, 0.17, CityPalette.paper),
        _billboard(-0.067, 0.14 + 0.23, 0.05, CityPalette.paper, rz: 0.16),
        _billboard(0.067, 0.14 + 0.23, 0.05, CityPalette.paper, rz: 0.16),
        const _Blob(0.148, 0.055, 0.32, 0.022, 0.022, 0.022, CityPalette.ink),
      ];
    case 'lamp':
      // A post, a foot and a round head whose centre is 0.4 tile up on the screen (where the glow halo is centred):
      // true heights are drawn at 0.6124 of their size, so the head's true height is 0.4 / 0.6124. Lit gold at night.
      const headZ = 0.4 / ClayView.heightFactor;
      return [
        const _Blob(0, 0, 0.02, 0.07, 0.07, 0.025, _trunk),
        const _Blob(0, 0, headZ / 2, 0.022, 0.022, headZ / 2, _trunk),
        _Blob(0, 0, headZ, 0.085, 0.085, 0.085, daylight ? _cream : const Color(0xFFFFD84A)),
      ];
    case 'hen':
      // Faces right (toward +x, -y on the board): tail, body, head, comb, beak, eye.
      return const [
        _Blob(-0.08, 0.08, 0.11, 0.04, 0.03, 0.05, _cream),
        _Blob(0, 0, 0.075, 0.09, 0.07, 0.07, _cream),
        _Blob(0.07, -0.07, 0.14, 0.045, 0.045, 0.045, _cream),
        _Blob(0.07, -0.07, 0.19, 0.02, 0.02, 0.025, Color(0xFFE5484D)),
        _Blob(0.115, -0.115, 0.14, 0.02, 0.012, 0.012, Color(0xFFFFA83A)),
        _Blob(0.095, -0.08, 0.155, 0.012, 0.012, 0.012, _ink),
      ];
    case 'fox':
      return const [
        _Blob(-0.2, 0.2, 0.1, 0.04, 0.03, 0.03, _cream),
        _Blob(-0.14, 0.14, 0.1, 0.09, 0.04, 0.04, _orange),
        _Blob(0, 0, 0.09, 0.13, 0.07, 0.08, _orange),
        _Blob(0.1, -0.14, 0.21, 0.02, 0.02, 0.04, _orange),
        _Blob(0.13, -0.08, 0.21, 0.02, 0.02, 0.04, _orange),
        _Blob(0.11, -0.11, 0.15, 0.06, 0.055, 0.055, _orange),
        _Blob(0.16, -0.16, 0.14, 0.03, 0.025, 0.025, _cream),
        _Blob(0.185, -0.185, 0.145, 0.012, 0.012, 0.012, _ink),
        _Blob(0.14, -0.1, 0.17, 0.012, 0.012, 0.012, _ink),
      ];
    case 'pine_light' || 'pine_dark':
      final leaf = key == 'pine_light' ? _leafLight : _leafDark;
      return [
        const _Blob(0, 0, 0.3, 0.035, 0.035, 0.32, _trunk),
        _Blob(0, 0, 0.5, 0.3, 0.3, 0.18, leaf),
        _Blob(0, 0, 0.78, 0.23, 0.23, 0.17, leaf),
        _Blob(0, 0, 1.04, 0.15, 0.15, 0.16, leaf),
      ];
    case 'ball_light' || 'ball_dark':
      return [
        const _Blob(0, 0, 0.45, 0.04, 0.04, 0.48, _trunk),
        _Blob(0, 0, 1.0, 0.28, 0.28, 0.27, key == 'ball_light' ? _leafLight : _leafDark),
      ];
    case 'bush_light' || 'bush_dark':
      final leaf = key == 'bush_light' ? _bushLight : _bushDark;
      return [_Blob(-0.07, 0.03, 0.12, 0.2, 0.2, 0.16, leaf), _Blob(0.08, -0.04, 0.1, 0.17, 0.17, 0.14, leaf)];
    default:
      final petal = _flowerColors[key];
      if (petal == null) throw ArgumentError.value(key, 'key', 'not a clay plant');
      return [
        const _Blob(-0.07, 0.03, 0.12, 0.2, 0.2, 0.16, _bushLight),
        const _Blob(0.08, -0.04, 0.1, 0.17, 0.17, 0.14, _bushLight),
        for (final (x, y, z) in flowerSpots) _Blob(x, y, z, 0.05, 0.05, 0.045, petal),
      ];
  }
}

/// The cache of clay scenery pictures. Holds ui images: call [dispose] when the board goes away.
class RallyClayScenery {
  RallyClayScenery({this.devicePixelRatio = 1});

  /// Device pixels per logical pixel; a change rebuilds the pictures on the next draw.
  double devicePixelRatio;

  final _plants = <String, RallyClayPlant>{};
  bool? _daylight;
  double? _unit;
  double? _dpr;

  /// How many pictures have been built in all (a frame that finds its pictures built adds none).
  int buildCount = 0;

  /// How many times the key (light, board unit, pixel ratio) changed, so every picture was dropped and rebuilt.
  int keyRebuilds = 0;

  /// How many pictures are alive now.
  int get liveCount => _plants.length;

  /// The picture of [key] for this light and board [unit], or null when it is not built for exactly this key.
  Image? imageFor(String key, {required bool daylight, required double unit}) {
    if (_daylight != daylight || _unit != unit || _dpr != devicePixelRatio) return null;
    return _plants[key]?.image;
  }

  /// Builds the picture of [key] for [daylight] and board [unit] at the current pixel ratio. The caller owns the image.
  RallyClayPlant build(String key, {required bool daylight, required double unit}) {
    buildCount++;
    final tw = rallyTileUnits * unit;
    final view = ClayView((x, y, h) => Offset((x - y) * tw / 2, (x + y) * tw / 4 - h * tw));
    final ellipsoids = <(ClayEllipsoid, _Blob)>[
      for (final b in _blobsFor(key, daylight: daylight))
        (
          ClayEllipsoid(
            center: ClayV3(b.x, b.y, b.z),
            axes: const [ClayV3(1, 0, 0), ClayV3(0, 1, 0), ClayV3(0, 0, 1)],
            radii: [b.rx, b.ry, b.rz],
          ),
          b,
        ),
    ];
    final ink = (tw * 0.02).clamp(1.0, double.infinity);
    var bounds = Rect.zero;
    final silhouettes = [for (final (e, _) in ellipsoids) e.outline(view).path];
    for (final p in silhouettes) {
      bounds = bounds == Rect.zero ? p.getBounds() : bounds.expandToInclude(p.getBounds());
    }
    bounds = bounds.inflate(ink + 1);
    final dpr = devicePixelRatio;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(dpr, dpr)
      ..translate(-bounds.left, -bounds.top);
    ClayInk.outline(canvas, silhouettes, width: ink);
    for (final (e, b) in ellipsoids) {
      e.paint(canvas, view, ClayShades(b.color, day: daylight));
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync((bounds.width * dpr).ceil(), (bounds.height * dpr).ceil());
    picture.dispose();
    return RallyClayPlant(image, Offset(-bounds.left, -bounds.top));
  }

  void _sync(bool daylight, double unit) {
    if (_daylight == daylight && _unit == unit && _dpr == devicePixelRatio) return;
    keyRebuilds++;
    _disposeImages();
    _daylight = daylight;
    _unit = unit;
    _dpr = devicePixelRatio;
  }

  void _disposeImages() {
    for (final p in _plants.values) {
      p.image.dispose();
    }
    _plants.clear();
  }

  /// Draws the plant [key] standing at [foot] on [canvas] for the stage's unit: a sway of -1 to 1 shears it about the
  /// foot by the same lean the code trees have (0.03 tile at the crown, 0.62 tile up).
  void paint(Canvas canvas, RallyStage stage, String key, Offset foot, {required bool daylight, double sway = 0}) {
    _sync(daylight, stage.unit);
    final plant = _plants[key] ??= build(key, daylight: daylight, unit: stage.unit);
    final dpr = devicePixelRatio;
    final w = plant.image.width / dpr;
    final h = plant.image.height / dpr;
    canvas.save();
    canvas.translate(foot.dx, foot.dy);
    if (sway != 0) {
      const lean = 0.03 / 0.62;
      canvas.transform(Float64List.fromList([1, 0, 0, 0, -sway * lean, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]));
    }
    canvas.drawImageRect(
      plant.image,
      Rect.fromLTWH(0, 0, plant.image.width.toDouble(), plant.image.height.toDouble()),
      Rect.fromLTWH(-plant.anchor.dx, -plant.anchor.dy, w, h),
      Paint()..filterQuality = FilterQuality.low,
    );
    canvas.restore();
  }

  /// Disposes every picture. The cache can be used again; it rebuilds on the next draw.
  void dispose() {
    _disposeImages();
    _daylight = null;
    _unit = null;
    _dpr = null;
  }
}
