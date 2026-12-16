import 'dart:math' as math;
import 'dart:ui';

/// A plain 3D vector in clay world space: x and y along the ground, z up, all in true tiles.
class ClayV3 {
  const ClayV3(this.x, this.y, this.z);

  final double x, y, z;

  ClayV3 operator +(ClayV3 o) => ClayV3(x + o.x, y + o.y, z + o.z);

  ClayV3 operator -(ClayV3 o) => ClayV3(x - o.x, y - o.y, z - o.z);

  ClayV3 operator *(double s) => ClayV3(x * s, y * s, z * s);

  double dot(ClayV3 o) => x * o.x + y * o.y + z * o.z;

  ClayV3 cross(ClayV3 o) => ClayV3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get length => math.sqrt(dot(this));

  ClayV3 get unit {
    final l = length;
    return l == 0 ? this : this * (1 / l);
  }
}

/// Maps a world point (x, y on the ground, h in the game's height tiles) to a screen point. It must be affine, as
/// every orthographic stage is. The clay toolkit never imports a stage, so each board hands its own in.
typedef ClayProjector = Offset Function(double x, double y, double h);

/// The clay view: a true orthographic camera at 30 degrees above the ground, looking along the board's diagonal,
/// and the one sun the clay art is lit by (the Blender "v7" sun: upper left, toward the viewer, 52 degrees up).
class ClayView {
  const ClayView(this.projector);

  final ClayProjector projector;

  /// A true height of 1 tile becomes this many game height tiles (cos 30 degrees over the square root of 2).
  static const heightFactor = 0.6123724356957945;

  /// The unit vector from the scene toward the viewer.
  static const viewer = ClayV3(0.6123724356957945, 0.6123724356957945, 0.5);

  /// The sun direction in world space, pointing from the scene toward the sun: about (-0.158, 0.592, 0.789).
  static final ClayV3 sun = _sunWorld();

  /// The half vector between the sun and the viewer: where the soft highlight sits.
  static final ClayV3 half = (sun + viewer).unit;

  /// Where a world point lands on the screen.
  Offset project(ClayV3 w) => projector(w.x, w.y, w.z * heightFactor);

  static ClayV3 _sunWorld() {
    // The sun is defined in view space (screen right, screen up, toward the viewer) and carried to the world.
    final lv = const ClayV3(-0.53, 0.53, 0.66).unit;
    final right = const ClayV3(1, -1, 0).unit;
    final toward = const ClayV3(1, 1, 0).unit;
    const up = ClayV3(0, 0, 1);
    final c30 = math.cos(math.pi / 6);
    final screenUp = up * c30 - toward * 0.5;
    return (right * lv.x + screenUp * lv.y + viewer * lv.z).unit;
  }
}
