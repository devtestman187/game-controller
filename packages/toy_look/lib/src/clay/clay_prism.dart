import 'dart:math' as math;
import 'dart:ui';

import 'clay_shades.dart';
import 'clay_view.dart';

/// One visible face of a prism, ready to draw.
class ClayFace {
  const ClayFace({
    required this.path,
    required this.normal,
    required this.ndl,
    required this.depth,
    required this.color,
  });

  /// The face outline on the screen.
  final Path path;

  /// The outward unit normal in the world.
  final ClayV3 normal;

  /// Lambert term: the normal dotted with the sun (negative when turned from the sun).
  final double ndl;

  /// Distance along the viewer direction; larger is nearer. Faces come back sorted far to near.
  final double depth;

  final Color color;
}

/// A prism: a convex footprint on the ground (world x, y) lifted from [z0] to [z1]. Lamp posts, cones' bases, curbs
/// and boxes are built from it. Faces are lit by Lambert against the clay sun and shaded from [ClayShades].
class ClayPrism {
  const ClayPrism({required this.footprint, required this.z0, required this.z1});

  /// A box centered on [center] (x, y), turned by [yaw], with half sizes [halfX] along the heading and [halfY]
  /// across, from [z0] to [z1].
  factory ClayPrism.box({
    required ClayV3 center,
    required double yaw,
    required double halfX,
    required double halfY,
    required double z0,
    required double z1,
  }) {
    final c = math.cos(yaw), s = math.sin(yaw);
    Offset corner(double u, double v) => Offset(center.x + u * c - v * s, center.y + u * s + v * c);
    return ClayPrism(
      footprint: [corner(halfX, halfY), corner(-halfX, halfY), corner(-halfX, -halfY), corner(halfX, -halfY)],
      z0: z0,
      z1: z1,
    );
  }

  final List<Offset> footprint;
  final double z0, z1;

  /// The face color for a Lambert term: turned from the sun is the dark shade, toward it fades mid to hi.
  static Color faceColor(ClayShades shades, double ndl) =>
      ndl <= 0 ? shades.dark : Color.lerp(shades.mid, shades.hi, ndl.clamp(0.0, 1.0))!;

  /// The faces that face the viewer (the top and the sides), sorted far to near.
  List<ClayFace> faces(ClayView view, ClayShades shades) {
    final out = <ClayFace>[];
    final n = footprint.length;
    var cx = 0.0, cy = 0.0;
    for (final p in footprint) {
      cx += p.dx;
      cy += p.dy;
    }
    cx /= n;
    cy /= n;
    for (var i = 0; i < n; i++) {
      final a = footprint[i], b = footprint[(i + 1) % n];
      var normal = ClayV3(b.dy - a.dy, -(b.dx - a.dx), 0).unit;
      // Point the normal away from the footprint's middle, whatever the winding.
      if (normal.x * ((a.dx + b.dx) / 2 - cx) + normal.y * ((a.dy + b.dy) / 2 - cy) < 0) normal = normal * -1;
      if (normal.dot(ClayView.viewer) <= 1e-9) continue;
      final corners = [ClayV3(a.dx, a.dy, z0), ClayV3(b.dx, b.dy, z0), ClayV3(b.dx, b.dy, z1), ClayV3(a.dx, a.dy, z1)];
      out.add(_face(view, shades, corners, normal));
    }
    const up = ClayV3(0, 0, 1);
    out.add(_face(view, shades, [for (final p in footprint) ClayV3(p.dx, p.dy, z1)], up));
    out.sort((p, q) => p.depth.compareTo(q.depth));
    return out;
  }

  ClayFace _face(ClayView view, ClayShades shades, List<ClayV3> corners, ClayV3 normal) {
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
      color: faceColor(shades, ndl),
    );
  }

  /// Draws every visible face, far to near.
  void paint(Canvas canvas, ClayView view, ClayShades shades) {
    for (final f in faces(view, shades)) {
      canvas.drawPath(f.path, Paint()..color = f.color);
    }
  }
}
