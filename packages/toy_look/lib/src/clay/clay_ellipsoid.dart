import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'clay_shades.dart';
import 'clay_view.dart';

/// A screen ellipse: the points [center] + E * u for u on the unit circle, with E the symmetric matrix
/// [[xx, xy], [xy, yy]].
class ClayEllipse {
  const ClayEllipse(this.center, this.xx, this.xy, this.yy);

  /// The ellipse of an affine image of the unit sphere, from the images of its three axis points relative to the
  /// center. E = sqrt(M * M^T), with M the 2x3 matrix whose columns are [cols].
  factory ClayEllipse.ofColumns(Offset center, List<Offset> cols) {
    var a = 0.0, b = 0.0, d = 0.0;
    for (final m in cols) {
      a += m.dx * m.dx;
      b += m.dx * m.dy;
      d += m.dy * m.dy;
    }
    final s = math.sqrt(math.max(0, a * d - b * b));
    final t = math.sqrt(a + d + 2 * s);
    if (t < 1e-12) return ClayEllipse(center, 0, 0, 0);
    return ClayEllipse(center, (a + s) / t, b / t, (d + s) / t);
  }

  final Offset center;
  final double xx, xy, yy;

  /// The ellipse as a path (the unit circle sent through E).
  Path get path => (Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 1))).transform(_matrix());

  /// The shorter semi-axis, roughly (cheap form, enough to size a highlight).
  double get minorRadius => math.sqrt(math.min(xx * xx + xy * xy, xy * xy + yy * yy));

  /// A screen point expressed in the unit disk that E maps to this ellipse.
  Offset toDisk(Offset q) {
    final det = xx * yy - xy * xy;
    if (det.abs() < 1e-12) return Offset.zero;
    final x = q.dx - center.dx, y = q.dy - center.dy;
    return Offset((yy * x - xy * y) / det, (-xy * x + xx * y) / det);
  }

  Float64List _matrix() => Float64List.fromList([xx, xy, 0, 0, xy, yy, 0, 0, 0, 0, 1, 0, center.dx, center.dy, 0, 1]);

  /// The 4x4 matrix (column major) that maps the unit disk onto this ellipse.
  Float64List get matrix => _matrix();
}

/// A clay ellipsoid: a center, three orthogonal unit axes and a radius along each, in true tiles.
///
/// Everything is closed form. The outline is the ellipse sqrt(M * M^T) of the 3x3 axis matrix M seen through the
/// view; the lit point is the surface point whose normal points along the sun (u = M^T L / |M^T L|); the ground
/// shadow is the ellipse of the same ellipsoid pushed along the sun onto the ground.
class ClayEllipsoid {
  /// An ellipsoid with three orthogonal unit [axes] (any handedness) and one radius along each.
  const ClayEllipsoid({required this.center, required this.axes, required this.radii});

  /// An ellipsoid turned by [yaw] radians about the vertical axis: radii.x along the heading, radii.y across, radii.z up.
  factory ClayEllipsoid.yawed({required ClayV3 center, required double yaw, required ClayV3 radii}) => ClayEllipsoid(
    center: center,
    axes: [ClayV3(math.cos(yaw), math.sin(yaw), 0), ClayV3(-math.sin(yaw), math.cos(yaw), 0), const ClayV3(0, 0, 1)],
    radii: [radii.x, radii.y, radii.z],
  );

  final ClayV3 center;
  final List<ClayV3> axes;
  final List<double> radii;

  /// How far toward the viewer a normal must point to count as facing it (the rim stays dark, not highlighted).
  static const minFacing = 0.05;

  ClayV3 _col(int i) => axes[i] * radii[i];

  /// The surface point for the unit-sphere point [s].
  ClayV3 pointAt(ClayV3 s) => center + _col(0) * s.x + _col(1) * s.y + _col(2) * s.z;

  /// The screen ellipse that outlines the ellipsoid.
  ClayEllipse outline(ClayView view) {
    final c = view.project(center);
    return ClayEllipse.ofColumns(c, [for (var i = 0; i < 3; i++) view.project(center + _col(i)) - c]);
  }

  /// The ellipse of the ground shadow cast along the sun: every point slides along the sun onto the ground (z = 0).
  ClayEllipse groundShadow(ClayView view) {
    final c = view.project(_toGround(center));
    return ClayEllipse.ofColumns(c, [for (var i = 0; i < 3; i++) view.project(_toGround(center + _col(i))) - c]);
  }

  static ClayV3 _toGround(ClayV3 w) => w - ClayView.sun * (w.z / ClayView.sun.z);

  /// The surface point that is brightest toward [dir], among the points facing the viewer. When the unconstrained
  /// point (normal along [dir]) faces away, the normal is clamped onto the viewer-facing side, which is exactly the
  /// maximum on the rim.
  ClayV3 surfacePointToward(ClayView view, ClayV3 dir) {
    var n = dir.unit;
    final v = ClayView.viewer;
    if (n.dot(v) < minFacing) {
      final flat = dir - v * dir.dot(v);
      n = flat.length < 1e-9 ? v : flat.unit * math.sqrt(1 - minFacing * minFacing) + v * minFacing;
    }
    // The unit-sphere point whose normal is n: u = M^T n / |M^T n|.
    final u = ClayV3(_col(0).dot(n), _col(1).dot(n), _col(2).dot(n)).unit;
    return pointAt(u);
  }

  /// The surface point with the brightest Lambert light.
  ClayV3 litSurfacePoint(ClayView view) => surfacePointToward(view, ClayView.sun);

  /// Where the brightest light falls on the screen.
  Offset litPoint(ClayView view) => view.project(litSurfacePoint(view));

  /// Where the soft highlight sits on the screen (the half vector between the sun and the viewer).
  Offset highlightPoint(ClayView view) => view.project(surfacePointToward(view, ClayView.half));

  /// Fills the ellipsoid with the radial clay gradient (hi, lit, mid, dark), brightest at the lit point, and an
  /// optional soft highlight blob. [highlight] 0 skips the blob (low detail draws no blur).
  void paint(Canvas canvas, ClayView view, ClayShades shades, {double highlight = 0.6}) {
    final e = outline(view);
    final path = e.path;
    final dh = e.toDisk(litPoint(view));
    final gradient = Gradient.radial(
      dh,
      1.0 + dh.distance * 0.85,
      [shades.hi, shades.lit, shades.mid, shades.dark],
      const [0, 0.32, 0.74, 1],
      TileMode.clamp,
      e.matrix,
    );
    canvas.drawPath(path, Paint()..shader = gradient);
    if (highlight > 0) {
      canvas.save();
      canvas.clipPath(path);
      final rad = e.minorRadius * 0.26;
      final color = shades.day ? const Color(0xFFFFFFFF) : const Color(0xFFE6EEFF);
      canvas.drawCircle(
        highlightPoint(view),
        rad,
        Paint()
          ..color = color.withValues(alpha: shades.day ? highlight : highlight * 0.55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.55),
      );
      canvas.restore();
    }
  }

  /// Draws the ground shadow ellipse. [blur] is a blur sigma in px; 0 draws a hard edge (low detail).
  void paintShadow(Canvas canvas, ClayView view, {required Color color, double blur = 0}) {
    final paint = Paint()..color = color;
    if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    canvas.drawPath(groundShadow(view).path, paint);
  }
}
