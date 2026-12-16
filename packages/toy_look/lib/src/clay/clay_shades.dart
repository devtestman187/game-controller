import 'dart:math' as math;
import 'dart:ui';

import 'clay_ink.dart';

/// The four shades of one clay color: [hi] (the soft highlight edge), [lit], [mid] and [dark] (the shaded rim).
///
/// By day they lean toward warm cream and violet ink. At night the base is cooled and darkened first. [dayLit]
/// keeps a part's day color at night (the cream inner ear tips, which stay cream in the Blender pictures).
class ClayShades {
  ClayShades(Color base, {required bool day, bool dayLit = false}) : this._(base, day || dayLit);

  ClayShades._(Color base, this.day)
    : hi = day ? _mix(base, ClayInk.warm, 0.5) : _mix(_night(base), ClayInk.moon, 0.3),
      lit = day ? _mix(base, ClayInk.warm, 0.14) : _night(base),
      mid = day ? _mix(base, ClayInk.color, 0.08) : _mix(_night(base), ClayInk.color, 0.2),
      dark = day ? _mix(base, ClayInk.color, 0.30) : _mix(_night(base), ClayInk.deepNight, 0.45);

  /// True when these shades are the day set (the board is by day, or the part is [dayLit]).
  final bool day;

  final Color hi, lit, mid, dark;

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t.clamp(0.0, 1.0))!;

  static Color _night(Color c) =>
      Color.from(alpha: c.a, red: c.r * 0.62, green: c.g * 0.8, blue: math.min(1, c.b * 0.9 + 0.04));
}
