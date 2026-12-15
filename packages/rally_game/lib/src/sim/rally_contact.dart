import 'dart:math' as math;

import 'rally_car.dart';
import 'rally_rules.dart';

/// Soft contact: overlapping cars are pushed apart a little each step. Only
/// positions move. Headings and speeds are never touched, so nothing spins.
/// [carSize] (1 to 0.5) shrinks the gap: smaller cars may sit closer.
void separateCars(List<RallyCar> cars, {double carSize = 1}) {
  final minGap = 2 * RallyRules.carRadiusTiles * carSize;
  for (var i = 0; i < cars.length; i++) {
    for (var j = i + 1; j < cars.length; j++) {
      final a = cars[i];
      final b = cars[j];
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist >= minGap) continue;
      // On the very same spot split sideways, along the first car's right.
      final nx = dist < 1e-9 ? -math.sin(a.heading) : dx / dist;
      final ny = dist < 1e-9 ? math.cos(a.heading) : dy / dist;
      final push = (minGap - dist) * RallyRules.contactSeparationShare / 2;
      a.x -= nx * push;
      a.y -= ny * push;
      b.x += nx * push;
      b.y += ny * push;
    }
  }
}
