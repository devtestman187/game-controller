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
import 'dart:ui' show Canvas, Color, FilterQuality, Image, Offset, Paint, Path, PictureRecorder, Rect;

import 'package:toy_look/toy_look.dart';

import 'rally_clay_palette.dart';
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

const _trunk = rallyClayTrunk;
const _leafLight = rallyClayLeafLight;
const _leafDark = rallyClayLeafDark;
const _bushLight = rallyClayBushLight;
const _bushDark = rallyClayBushDark;

const _flowerColors = {
  'flower_pink': rallyClayFlowerPink,
  'flower_yellow': rallyClayFlowerYellow,
  'flower_white': rallyClayFlowerWhite,
  'flower_lavender': rallyClayFlowerLavender,
};

/// One ellipsoid of a plant, around the foot: center (x, y on the ground, z up) and radii, in true tiles.
class _Blob {
  const _Blob(this.x, this.y, this.z, this.rx, this.ry, this.rz, this.color);
  final double x, y, z, rx, ry, rz;
  final Color color;
}

const _cream = rallyClayCream;
const _orange = rallyClayOrange;
const _ink = rallyClayInk;

/// The keys of the clay item pictures (S4): the four items that are one upright picture each. They stand on the same
/// cache as the plants; the pad, puddle and warning stripe lie flat on the road and are drawn live.
const rallyClayItemKeys = ['bolt', 'shield', 'cone', 'rabbit'];

/// A blob of a picture that faces the viewer, placed by its screen offset: [sx] tiles right of the foot and [sy] tiles
/// up (screen tile units, as the flat item code uses). Along the screen's right (x up by [sx], y down by [sx]).
_Blob _billboard(double sx, double sy, double r, Color color, {double rz = 0}) =>
    _Blob(sx, -sx, sy / ClayView.heightFactor, r, r, rz == 0 ? r : rz, color);

/// An upright extruded plate that faces the viewer (the bolt and the shield): a flat outline in screen tile units
/// ([Offset.dx] right of the foot, [Offset.dy] up, as the flat item code uses) pushed back [_plateThickness] true tiles.
/// Its front face, the upward-facing edges (the visible top and shoulders) are lit by Lambert like a prism's faces.
class _Plate {
  const _Plate(this.outline, this.color, {this.dayLit = false, this.mark = const []});
  final List<Offset> outline;
  final Color color;

  /// Keeps the day shades at night (a bolt is a lit pickup).
  final bool dayLit;

  /// A highlight bar drawn on the front face, in the same screen tile units.
  final List<Offset> mark;
}

const _plateThickness = 0.05;
const _plateFront = ClayV3(0.7071067811865476, 0.7071067811865476, 0);

/// The world point of a plate point [p] (screen tile units) pushed [back] true tiles away from the viewer.
ClayV3 _onPlate(Offset p, double back) =>
    ClayV3(p.dx - back * _plateFront.x, -p.dx - back * _plateFront.y, p.dy / ClayView.heightFactor);

/// The heater shield's outline: a flat top, straight sides, then both sides curve in to one point below.
List<Offset> _shieldOutline() {
  const top = 0.5, halfWide = 0.16, shoulder = 0.3;
  const p0 = Offset(halfWide, shoulder), c1 = Offset(halfWide, 0.17), c2 = Offset(0.07, 0.12), p3 = Offset(0, 0.03);
  Offset cubic(double t) {
    final u = 1 - t;
    return p0 * (u * u * u) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + p3 * (t * t * t);
  }

  final right = [for (var i = 0; i <= 4; i++) cubic(i / 5)];
  return [
    const Offset(-halfWide, top),
    const Offset(halfWide, top),
    ...right,
    p3,
    for (final p in right.reversed) Offset(-p.dx, p.dy),
  ];
}

/// The bolt's zigzag, the same silhouette as the flat bolt, floating 0.3 tile up.
final _boltOutline = [
  for (final p in const [
    Offset(0.0, 0.30),
    Offset(0.12, 0.30),
    Offset(0.04, 0.08),
    Offset(0.13, 0.08),
    Offset(-0.06, -0.30),
    Offset(-0.02, -0.02),
    Offset(-0.11, -0.02),
  ])
    Offset(p.dx, 0.3 + p.dy),
];

final _plates = {
  'bolt': _Plate(_boltOutline, CityPalette.gold, dayLit: true),
  'shield': _Plate(
    _shieldOutline(),
    CityPalette.sky,
    mark: const [Offset(-0.12, 0.45), Offset(-0.07, 0.45), Offset(-0.07, 0.25), Offset(-0.12, 0.25)],
  ),
};

/// The visible faces of [plate] (the sides facing up, then the front face) and its highlight bar, ready to draw.
({List<ClayFace> faces, Path? mark, Color markColor}) _plateFaces(_Plate plate, ClayView view, bool daylight) {
  final shades = ClayShades(plate.color, day: daylight, dayLit: plate.dayLit);
  final o = plate.outline;
  var area = 0.0;
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    area += a.dx * b.dy - b.dx * a.dy;
  }
  ClayFace face(List<ClayV3> corners, ClayV3 normal) {
    var mid = const ClayV3(0, 0, 0);
    for (final c in corners) {
      mid = mid + c;
    }
    mid = mid * (1 / corners.length);
    final ndl = normal.dot(ClayView.sun);
    return ClayFace(
      path: Path()..addPolygon([for (final c in corners) view.project(c)], true),
      normal: normal,
      ndl: ndl,
      depth: mid.dot(ClayView.viewer),
      color: ClayPrism.faceColor(shades, ndl),
    );
  }

  final sides = <ClayFace>[];
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    // The outward normal of an edge of the plate (the edge cross the front direction, turned for the winding).
    var normal = (_onPlate(b, 0) - _onPlate(a, 0)).cross(_plateFront).unit;
    if (area > 0) normal = normal * -1;
    if (normal.dot(ClayView.viewer) <= 1e-9) continue;
    sides.add(
      face([_onPlate(a, 0), _onPlate(b, 0), _onPlate(b, _plateThickness), _onPlate(a, _plateThickness)], normal),
    );
  }
  sides.sort((p, q) => p.depth.compareTo(q.depth));
  final front = face([for (final p in o) _onPlate(p, 0)], _plateFront);
  Path? mark;
  if (plate.mark.isNotEmpty) {
    // A hair in front of the face so the bar is never lost in the face.
    mark = Path()..addPolygon([for (final p in plate.mark) view.project(_onPlate(p, -0.002))], true);
  }
  final markColor = ClayPrism.faceColor(ClayShades(CityPalette.paper, day: daylight), front.ndl);
  return (faces: [...sides, front], mark: mark, markColor: markColor);
}

List<_Blob> _blobsFor(String key, {bool daylight = true}) {
  const flowerSpots = [(-0.02, -0.06, 0.25), (-0.11, 0.05, 0.2), (0.1, 0.07, 0.19)];
  switch (key) {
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
        _Blob(0, 0, headZ, 0.085, 0.085, 0.085, daylight ? _cream : rallyClayLampLitGold),
      ];
    case 'hen':
      // Faces right (toward +x, -y on the board): tail, body, head, comb, beak, eye.
      return const [
        _Blob(-0.08, 0.08, 0.11, 0.04, 0.03, 0.05, _cream),
        _Blob(0, 0, 0.075, 0.09, 0.07, 0.07, _cream),
        _Blob(0.07, -0.07, 0.14, 0.045, 0.045, 0.045, _cream),
        _Blob(0.07, -0.07, 0.19, 0.02, 0.02, 0.025, rallyClayCombRed),
        _Blob(0.115, -0.115, 0.14, 0.02, 0.012, 0.012, rallyClayBeakOrange),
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
    final plate = _plates[key];
    final plateLook = plate == null ? null : _plateFaces(plate, view, daylight);
    final ellipsoids = <(ClayEllipsoid, _Blob)>[
      if (plate == null)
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
    final silhouettes = [
      for (final (e, _) in ellipsoids) e.outline(view).path,
      if (plateLook != null)
        for (final f in plateLook.faces) f.path,
    ];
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
    if (plateLook != null) {
      for (final f in plateLook.faces) {
        canvas.drawPath(f.path, Paint()..color = f.color);
      }
      if (plateLook.mark != null) canvas.drawPath(plateLook.mark!, Paint()..color = plateLook.markColor);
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
