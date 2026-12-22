// A scripted driver for the trace recorder: it follows the road and swings onto
// every hazard it is after, so a short race hits them on purpose.
import 'dart:math' as math;

import 'package:rally_game/rally_game.dart';

// How far ahead of the car it aims, and how close a hazard must be to aim at it.
const double _aheadTiles = 1.2;
const double _noticeTiles = 2.5;

// Where it drives to miss a shield it does not want: this far right of centre.
const double _missTiles = 0.8;

// Heading error (radians) it leaves alone.
const double _deadband = 0.05;

class HazardDriver implements RallyInputSource {
  HazardDriver(this.seek);

  /// The item kinds it drives onto. A shield not named here is driven round.
  final Set<RallyItemKind> seek;

  @override
  Steer steerFor(String playerId, RallyView view) {
    final car = view.cars.firstWhere((c) => c.id == playerId);
    final at = car.progress + _aheadTiles;
    final p = view.track.pointAt(at);
    final t = view.track.tangentAt(at);
    final side = _side(view.track, car.progress);
    final aim = math.atan2(p.dy + t.dx * side - car.y, p.dx - t.dy * side - car.x);
    var error = (aim - car.heading) % (2 * math.pi);
    if (error > math.pi) error -= 2 * math.pi;
    if (error > _deadband) return Steer.right;
    if (error < -_deadband) return Steer.left;
    return Steer.none;
  }

  // The offset right of the centre to drive at, set by the next item it cares about.
  double _side(RallyTrack track, double progress) {
    var nearest = _noticeTiles;
    var side = 0.0;
    for (final item in track.items) {
      final wanted = seek.contains(item.kind);
      if (!wanted && item.kind != RallyItemKind.shield) continue;
      // Kept a quarter tile past the item, so it does not swing away early.
      final ahead = (item.progress - progress + 0.25) % track.length;
      if (ahead >= nearest) continue;
      nearest = ahead;
      side = wanted ? item.lateral : _missTiles;
    }
    return side;
  }
}
