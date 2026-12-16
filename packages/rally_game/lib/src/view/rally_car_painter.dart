/// Paints one Wind-Up Rally car: a small toy-car model made of two boxes (hull and cabin),
/// four wheels, a soft shadow, a face on the windshield and an accessory on the roof.
///
/// The model's corner points are given in the car's own frame (forward, sideways, up, in
/// tiles) and rotated by the car's real heading in tile space before they are projected, so a
/// turn is smooth; the eight 45 degree headings are just the poses it passes through.
///
/// Path budget: at most 30 paths per car at normal detail and 18 at low. Normal is about 22:
/// shadow 1, wheels 4, hull 3 faces and an outline, cabin 3 faces, glass and an outline, the
/// face 1, the accessory up to 4 and the wind-up key 3 (stem, bow, outline). Low is about 9:
/// shadow, one body path, one batched wheel path, glass, the accessory and the key (one path).
library;

import 'dart:math' as math;
import 'dart:ui' show BlurStyle, Canvas, Color, MaskFilter, Offset, Paint, PaintingStyle, Path, Rect, StrokeJoin;

import 'package:flutter/painting.dart' show HSLColor;
import 'package:toy_look/toy_look.dart';

import '../sim/rally_view.dart';
import 'rally_art.dart';
import 'rally_car_sprites.dart';
import 'rally_clay_car.dart';
import 'rally_detail.dart';
import 'rally_lighting.dart' show rallyTreeShadowColor;
import 'rally_stage.dart';

/// How a car looks: the body color, the roof accessory, the windshield face and whether a
/// computer drives it (a computer car is a little paler).
class RallyCarLook {
  const RallyCarLook({
    required this.body,
    this.accessory = ToyAccessory.ears,
    this.face = ToyFace.smile,
    this.cpu = false,
    this.colourSlot,
  });

  /// The character's colour slot, 1 to 6, which picks the sprite car's body. Null (a look made from a color alone)
  /// draws the code car even with art on.
  final int? colourSlot;

  final Color body;
  final ToyAccessory accessory;
  final ToyFace face;
  final bool cpu;
}

/// The nearest of the 8 headings (45 degree steps) to [heading] radians: 0 is +x in tile space,
/// then 1 to 7 turn toward +y, so 2 is +y, 4 is -x and 6 is -y.
int rallyHeadingIndex(double heading) => (heading / (math.pi / 4)).round() % 8;

/// The model, in tiles: the hull box, the cabin box on top of it, and the wheels.
const _hullU = 0.62;
const _hullV = 0.38;
const _hullBottom = 0.06;
const _hullTop = 0.2;
const _cabinBack = -0.32;
const _cabinFront = 0.18;
const _cabinV = 0.27;
const _cabinTop = 0.5;

/// The nose: a low hood block on the hull, in front of the cabin, so the direction of travel
/// reads from the shape alone. The rear is a plain cabin back.
const _hoodFront = 0.58;
const _hoodV = 0.3;
const _hoodTop = 0.27;
const _wheelRadius = 0.11;
const _wheelU = 0.38;
const _wheelV = 0.4;
const _wheelSides = 8;

/// The glass on the cabin's face, in tiles above the ground and from the middle sideways.
const _glassBottom = 0.3;
const _glassTop = 0.46;
const _glassV = 0.2;
const _glassColor = Color(0xFFBFE6F5);

/// How the body color is shifted: the top toward white, the dark side toward black.
const _topLift = 0.35;
const _darkKeep = 0.6;
const _cpuMix = 0.3;
const _cpuGrey = Color(0xFF9A9A9A);

/// Extra yaw in degrees of a drifting car's nose, by drift tier, toward the turn. A drift shows
/// from its first moment (tier 0 at 3 degrees); a car not drifting is drawn square.
const _driftYawDegrees = [3.0, 6.0, 12.0];

/// The face and accessory sizes as shares of a tile's width, and the outline width.
const _faceShare = 0.12;
const _accessoryShare = 0.1;
const _outlineShare = 0.011;
const _minOutlinePx = 1.0;

/// The ground shadow: the radius of its circle in tiles, and its blur as a share of a tile.
const _shadowRadius = 0.66;
const _shadowBlurShare = 0.04;

/// The wind-up key out of the car's back: a stem and a two-lobed bow, brass, turning about the
/// car's long axis 1.5 turns a second while it runs, on the light clock (so it holds still under
/// reduced motion). Sizes in tiles; it scales with the car.
const _keyStemStart = -0.62;
const _keyStemEnd = -0.72;
const _keyStemHalf = 0.03;
const _keyZ = 0.3;
const _keyLobeReach = 0.1;
const _keyLobeRadius = 0.08;
const _keyLobeSides = 6;
const _keyTurnsPerSecond = 1.5;
const _keyRestSpeed = 0.5;

/// A car's little bounce in tiles while it runs, and how fast.
const _bobTiles = 0.008;
const _bobSpeed = 14.0;

/// Draws [car] on [canvas]: shadow, far wheels, hull, cabin, glass, near wheels, the face and
/// then the accessory. [driftSide] (-1, 0 or 1) is the way a drifting car's nose turns; the car
/// view has no steering sign, so the caller passes it. [time] is the clock in seconds; [lightTime] (default [time]) is the
/// light clock for the body bob. [toyLook] is the
/// host's look, for the accessory's shade; null draws it with no shader.
void paintRallyCar(
  Canvas canvas,
  RallyStage stage,
  RallyCarView car,
  RallyCarLook look, {
  RallyDetail detail = RallyDetail.normal,
  double time = 0,
  double? lightTime,
  ToyColors colors = ToyColors.sunny,
  double driftSide = 1,
  ToyLook? toyLook,
  bool daylight = false,
  double scale = 1,
  RallyArt? art,
  Map<String, int>? headingHold,
  bool clay = false,
}) {
  final normal = detail == RallyDetail.normal;
  final tier = car.driftTier.clamp(0, _driftYawDegrees.length - 1);
  final yaw = car.heading + driftSide * (car.drifting ? _driftYawDegrees[tier] : 0.0) * math.pi / 180;
  final bob = normal && car.speed > 0.5 ? _bobTiles * scale * math.sin((lightTime ?? time) * _bobSpeed) : 0.0;
  if (clay) {
    // The clay look (new look, behind the switch): live at the true heading; the bob and key turn are today's.
    paintRallyClayCar(
      canvas,
      stage,
      car,
      look,
      yaw: yaw,
      lift: bob,
      scale: scale,
      detail: detail,
      daylight: daylight,
      keyAngle: car.speed > _keyRestSpeed ? 2 * math.pi * _keyTurnsPerSecond * (lightTime ?? time) : 0.0,
    );
    return;
  }
  final sprites = art?.cars;
  final slot = look.colourSlot;
  if (sprites != null &&
      slot != null &&
      paintRallyCarSprites(
        canvas,
        stage,
        sprites,
        car,
        yaw: yaw,
        colourSlot: slot,
        accessory: look.accessory,
        cpu: look.cpu,
        keyAngle: car.speed > _keyRestSpeed ? 2 * math.pi * _keyTurnsPerSecond * (lightTime ?? time) : 0.0,
        lift: bob,
        daylight: daylight,
        scale: scale,
        headingHold: headingHold,
      )) {
    return;
  }
  final m = _Model(stage, car.x, car.y, yaw, bob, scale);
  final tw = stage.tileWidth;
  final ink = math.max(_minOutlinePx, tw * _outlineShare);
  final base = look.cpu ? Color.lerp(look.body, _cpuGrey, _cpuMix)! : look.body;
  final shades = _shades(base);

  // The key sticks out of the back: behind the bodies when the front faces the viewer, else in front.
  final keyAngle = car.speed > _keyRestSpeed ? 2 * math.pi * _keyTurnsPerSecond * (lightTime ?? time) : 0.0;
  final keyBehind = _Model.faces(m.cosY, m.sinY);

  _paintShadow(canvas, m, tw, normal, daylight);
  if (normal) _paintWheels(canvas, m, colors, near: false);
  if (keyBehind) _paintKey(canvas, m, keyAngle, colors, ink, normal);
  _paintBodies(canvas, m, shades, colors, ink, normal);
  final glass = _paintGlass(canvas, m);
  if (!keyBehind) _paintKey(canvas, m, keyAngle, colors, ink, normal);
  if (normal) {
    _paintWheels(canvas, m, colors, near: true);
  } else {
    _paintWheelsLow(canvas, m, colors);
  }
  final faceRadius = tw * _faceShare * scale;
  // The face only shows on the side that faces forward. A car driving away from the viewer
  // (or side-on) shows a plain rear with its back window and no face.
  if (_Model.faces(m.cosY, m.sinY)) {
    if (normal) {
      paintToyFace(canvas, look.face, glass, faceRadius, ink, colors);
    } else {
      final dot = Paint()..color = colors.ink;
      for (final side in const [-1.0, 1.0]) {
        canvas.drawCircle(glass + Offset(side * 0.34, -0.3) * faceRadius, faceRadius * 0.16, dot);
      }
    }
  }
  final radius = tw * _accessoryShare * scale;
  final roof = m.at(_cabinFront - 0.5 * (_cabinFront - _cabinBack), 0, _cabinTop);
  // The host's look when it gives one (its shade program too); else a plain TV look with no shader.
  final accessoryLook =
      toyLook ??
      ToyLook(
        palette: ToyPalette.sunny,
        colors: colors,
        sizes: ToySizes.tv,
        type: ToyType.tv,
        shade: null,
        backdrop: null,
        effects: false,
      );
  paintAccessory(canvas, look.accessory, roof + Offset(0, radius * 0.9), radius, shades.top, accessoryLook);
}

/// The three shades of a body color: a light top, the color itself for the sunlit side, a dark side.
({Color top, Color mid, Color dark}) _shades(Color body) {
  final hsl = HSLColor.fromColor(body);
  final l = hsl.lightness;
  return (
    top: hsl.withLightness(l + (1 - l) * _topLift).toColor(),
    mid: body,
    dark: hsl.withLightness(l * _darkKeep).toColor(),
  );
}

/// The car's frame: where a point (forward [u], sideways [v], up [z], in tiles) lands on screen.
class _Model {
  _Model(this.stage, this.x, this.y, this.yaw, this.lift, this.scale) : cosY = math.cos(yaw), sinY = math.sin(yaw);

  final RallyStage stage;
  final double x;
  final double y;
  final double yaw;
  final double lift;

  /// The car's size as a share of its normal size; the model's u, v and z are multiplied by it.
  final double scale;
  final double cosY;
  final double sinY;

  Offset at(double u, double v, double z) {
    final su = u * scale, sv = v * scale;
    return stage.project(x + su * cosY - sv * sinY, y + su * sinY + sv * cosY, z * scale + lift);
  }

  /// True when a face whose outward normal is ([nx], [ny]) in tile space turns toward the viewer.
  static bool faces(double nx, double ny) => nx + ny > 1e-6;

  /// Mid (sunlit, screen left) or dark (screen right) shade for a side with normal ([nx], [ny]).
  static bool isDark(double nx, double ny) => nx - ny > 1e-6;
}

/// City's ground shadow: violet by day, the navy at night ([rallyTreeShadowColor]).
void _paintShadow(Canvas canvas, _Model m, double tw, bool normal, bool daylight) {
  final c = m.stage.project(m.x, m.y);
  final r = _shadowRadius * tw * m.scale;
  final path = Path()..addOval(Rect.fromCenter(center: c, width: r * 1.41, height: r * 0.71));
  final paint = Paint()..color = rallyTreeShadowColor(daylight: daylight);
  if (normal) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, tw * _shadowBlurShare);
  canvas.drawPath(path, paint);
}

/// The box's four side faces (those that turn toward the viewer) and its top, in three shades.
/// At low detail the faces are left to the single hull path.
void _paintBodies(
  Canvas canvas,
  _Model m,
  ({Color top, Color mid, Color dark}) shades,
  ToyColors colors,
  double ink,
  bool normal,
) {
  const hull = _Box(-_hullU, _hullU, -_hullV, _hullV, _hullBottom, _hullTop);
  const cabin = _Box(_cabinBack, _cabinFront, -_cabinV, _cabinV, _hullTop, _cabinTop);
  const hood = _Box(_cabinFront, _hoodFront, -_hoodV, _hoodV, _hullTop, _hoodTop);
  if (!normal) {
    final points = [...hull.corners(m), ...cabin.corners(m), ...hood.corners(m)];
    canvas.drawPath(_through(_convexHull(points)), Paint()..color = shades.mid);
    return;
  }
  // The hood is behind the cabin when the car drives away, and in front of it when it comes toward us.
  final hoodLast = _Model.faces(m.cosY, m.sinY);
  for (final box in hoodLast ? [hull, cabin, hood] : [hull, hood, cabin]) {
    box.paint(canvas, m, shades);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink
      ..strokeJoin = StrokeJoin.round
      ..color = colors.ink;
    canvas.drawPath(_through(_convexHull(box.corners(m))), outline);
  }
}

class _Box {
  const _Box(this.u0, this.u1, this.v0, this.v1, this.z0, this.z1);

  final double u0, u1, v0, v1, z0, z1;

  List<Offset> corners(_Model m) => [
    for (final u in [u0, u1])
      for (final v in [v0, v1])
        for (final z in [z0, z1]) m.at(u, v, z),
  ];

  void paint(Canvas canvas, _Model m, ({Color top, Color mid, Color dark}) shades) {
    final c = m.cosY, s = m.sinY;
    // (outward normal in tile space, the quad's corners)
    final sides = <(double, double, List<Offset>)>[
      (c, s, [m.at(u1, v0, z0), m.at(u1, v1, z0), m.at(u1, v1, z1), m.at(u1, v0, z1)]),
      (-c, -s, [m.at(u0, v0, z0), m.at(u0, v1, z0), m.at(u0, v1, z1), m.at(u0, v0, z1)]),
      (-s, c, [m.at(u0, v1, z0), m.at(u1, v1, z0), m.at(u1, v1, z1), m.at(u0, v1, z1)]),
      (s, -c, [m.at(u0, v0, z0), m.at(u1, v0, z0), m.at(u1, v0, z1), m.at(u0, v0, z1)]),
    ];
    for (final (nx, ny, quad) in sides) {
      if (!_Model.faces(nx, ny)) continue;
      canvas.drawPath(_through(quad), Paint()..color = _Model.isDark(nx, ny) ? shades.dark : shades.mid);
    }
    final top = [m.at(u0, v0, z1), m.at(u1, v0, z1), m.at(u1, v1, z1), m.at(u0, v1, z1)];
    canvas.drawPath(_through(top), Paint()..color = shades.top);
  }
}

/// The glass on the cabin's front face, or its back face when the front turns away. Returns the
/// middle of the glass, where the face goes.
Offset _paintGlass(Canvas canvas, _Model m) {
  final front = _Model.faces(m.cosY, m.sinY) || (m.cosY + m.sinY).abs() <= 1e-6;
  final u = front ? _cabinFront : _cabinBack;
  final quad = [
    m.at(u, -_glassV, _glassBottom),
    m.at(u, _glassV, _glassBottom),
    m.at(u, _glassV, _glassTop),
    m.at(u, -_glassV, _glassTop),
  ];
  canvas.drawPath(_through(quad), Paint()..color = _glassColor);
  return m.at(u, 0, (_glassBottom + _glassTop) / 2);
}

/// The wind-up key: a stem along the car's long axis and a bow of two lobes across it. At angle 0
/// the lobes are upright; turning shows as the bow narrowing and widening. Normal detail draws the
/// stem and the bow as two brass fills with one ink outline; low draws them as one brass path.
void _paintKey(Canvas canvas, _Model m, double angle, ToyColors colors, double ink, bool normal) {
  final stem = [
    for (final u in const [_keyStemStart, _keyStemEnd])
      for (final w in const [-_keyStemHalf, _keyStemHalf]) m.at(u, w, _keyZ + w),
  ];
  final stemPath = _through(_convexHull(stem));
  final bow = Path();
  final sa = math.sin(angle), ca = math.cos(angle);
  for (final side in const [-1.0, 1.0]) {
    final cv = side * _keyLobeReach * sa;
    final cz = _keyZ + side * _keyLobeReach * ca;
    final lobe = [
      for (var i = 0; i < _keyLobeSides; i++)
        m.at(
          _keyStemEnd,
          cv + _keyLobeRadius * math.cos(2 * math.pi * i / _keyLobeSides),
          cz + _keyLobeRadius * math.sin(2 * math.pi * i / _keyLobeSides),
        ),
    ];
    bow.addPath(_through(lobe), Offset.zero);
  }
  final brass = Paint()..color = ToyLight.keyBrass;
  if (!normal) {
    canvas.drawPath(
      Path()
        ..addPath(stemPath, Offset.zero)
        ..addPath(bow, Offset.zero),
      brass,
    );
    return;
  }
  canvas.drawPath(stemPath, brass);
  canvas.drawPath(bow, brass);
  canvas.drawPath(
    Path()
      ..addPath(stemPath, Offset.zero)
      ..addPath(bow, Offset.zero),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink
      ..strokeJoin = StrokeJoin.round
      ..color = colors.ink,
  );
}

Path _wheel(_Model m, double u, double v) {
  final path = Path();
  for (var i = 0; i < _wheelSides; i++) {
    final a = 2 * math.pi * i / _wheelSides;
    final p = m.at(u + _wheelRadius * math.cos(a), v, _hullBottom + _wheelRadius * (1 + math.sin(a)) * 0.9);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

/// Which side's wheels are toward the viewer: +1 for the +v side, -1 for the other.
double _nearSide(_Model m) => _Model.faces(-m.sinY, m.cosY) ? 1 : -1;

void _paintWheels(Canvas canvas, _Model m, ToyColors colors, {required bool near}) {
  final side = near ? _nearSide(m) : -_nearSide(m);
  for (final u in const [-_wheelU, _wheelU]) {
    canvas.drawPath(_wheel(m, u, side * _wheelV), Paint()..color = colors.ink);
  }
}

void _paintWheelsLow(Canvas canvas, _Model m, ToyColors colors) {
  final side = _nearSide(m);
  final path = Path()
    ..addPath(_wheel(m, -_wheelU, side * _wheelV), Offset.zero)
    ..addPath(_wheel(m, _wheelU, side * _wheelV), Offset.zero);
  canvas.drawPath(path, Paint()..color = colors.ink);
}

Path _through(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final p in points.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// The convex hull of [points] (monotone chain), the silhouette of a box.
List<Offset> _convexHull(List<Offset> points) {
  final p = [...points]..sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  double cross(Offset o, Offset a, Offset b) => (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  final lower = <Offset>[];
  for (final pt in p) {
    while (lower.length >= 2 && cross(lower[lower.length - 2], lower.last, pt) <= 0) {
      lower.removeLast();
    }
    lower.add(pt);
  }
  final upper = <Offset>[];
  for (final pt in p.reversed) {
    while (upper.length >= 2 && cross(upper[upper.length - 2], upper.last, pt) <= 0) {
      upper.removeLast();
    }
    upper.add(pt);
  }
  return [...lower..removeLast(), ...upper..removeLast()];
}
