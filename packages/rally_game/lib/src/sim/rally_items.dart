import 'dart:math' as math;

import 'rally_car.dart';
import 'rally_rabbit.dart';
import 'rally_rules.dart';
import 'rally_track.dart';

/// The item world of a race: where each item sits, the rabbit, and one
/// [RallyCarItems] per car (items are taken per car, not for everyone).
class RallyItems {
  RallyItems({required this.track, required this.rabbit, required this.cars, this.carSize = 1.0}) {
    for (final spec in track.items) {
      final p = track.pointAt(spec.progress);
      final t = track.tangentAt(spec.progress);
      // The right of the heading is (-ty, tx).
      positions.add(RallyVec(p.dx - t.dy * spec.lateral, p.dy + t.dx * spec.lateral));
    }
  }

  final RallyTrack track;
  final RallyRabbit rabbit;

  /// The Car size setting (1 to 0.5): every item's hit reach and the rabbit's half-length scale by it.
  final double carSize;

  /// The race's cars by id (shared with the sim).
  final Map<String, RallyCar> cars;

  /// World position of each item, in track item order.
  final List<RallyVec> positions = [];

  final Map<String, RallyCarItems> _byCar = {};

  /// The item state of the car with this id, made on first use.
  RallyCarItems of(String id) => _byCar.putIfAbsent(id, () => RallyCarItems(cars[id]!, this));
}

/// What one car has taken and which slow effect it is under.
class RallyCarItems {
  RallyCarItems(this.car, this._world);

  final RallyCar car;
  final RallyItems _world;

  final Set<int> _taken = {};
  final Set<int> _inside = {};
  int _lastRabbitHit = -1;

  double _slowFactor = 1;
  double _slowRemaining = 0;

  /// Indexes (in track item order) of the bolts, shields and cones this car
  /// has taken this lap.
  Set<int> get takenItems => Set.unmodifiable(_taken);

  /// Current slow factor (1 when none) and the time it has left.
  double get slowFactor => _slowRemaining > 0 ? _slowFactor : 1;
  double get slowRemaining => _slowRemaining;

  /// A new lap begins: bolts, shields and cones come back for this car.
  void lapStarted() {
    _taken.clear();
    car.boltsThisLap = 0;
  }

  /// Starts a slow. Slow effects never stack. The rule: the strongest factor
  /// (the lowest number) wins, and the longer remaining time wins, each on its
  /// own; the pair then runs as one effect.
  void applySlow(double factor, double seconds) {
    _slowFactor = _slowRemaining > 0 ? math.min(_slowFactor, factor) : factor;
    _slowRemaining = math.max(_slowRemaining, seconds);
  }

  // Events of the last [update] (only padBoost for now).
  final List<RallyCarEvent> _events = [];

  /// What the last [update] did to this car: padBoost on a pad entered.
  List<RallyCarEvent> get events => List.unmodifiable(_events);

  /// Checks pickups and hits after the car moved; [time] is the sim time.
  void update(double dt, double time, {required bool backHalf}) {
    _events.clear();
    if (_slowRemaining > 0) _slowRemaining = math.max(0, _slowRemaining - dt);
    final specs = _world.track.items;
    for (var i = 0; i < specs.length; i++) {
      final spec = specs[i];
      final pos = _world.positions[i];
      final dx = car.x - pos.dx;
      final dy = car.y - pos.dy;
      final shieldBack = spec.kind == RallyItemKind.shield && backHalf;
      final radius =
          (shieldBack ? RallyRules.shieldPickupRadiusBackHalfTiles : RallyRules.itemPickupRadiusTiles) * _world.carSize;
      final inside = dx * dx + dy * dy < radius * radius;
      final entered = inside && !_inside.contains(i);
      if (inside) {
        _inside.add(i);
      } else {
        _inside.remove(i);
      }
      if (inside && !_taken.contains(i)) _touch(i, spec.kind, entered);
    }
    _checkRabbit(time);
    car.speedScale = slowFactor;
  }

  // [entered] is true on the first step inside; pads and puddles act only then.
  void _touch(int index, RallyItemKind kind, bool entered) {
    switch (kind) {
      case RallyItemKind.pad:
        if (entered) {
          car.grantBoost(RallyRules.padBoostSeconds);
          _events.add(RallyCarEvent.padBoost);
        }
      case RallyItemKind.puddle:
        if (!entered || _absorbed()) return;
        final share = car.drifting ? RallyRules.puddleDriftingFactor : 1.0;
        applySlow(1 - RallyRules.puddleSpeedLoss * share, RallyRules.puddleSeconds);
      case RallyItemKind.bolt:
        _taken.add(index);
        car.bolts++;
        car.boltsThisLap++;
        if (car.bolts % RallyRules.boltsPerBoost == 0) car.grantBoost(RallyRules.boltBoostSeconds);
      case RallyItemKind.shield:
        if (car.hasShield) return;
        _taken.add(index);
        car.hasShield = true;
      case RallyItemKind.cone:
        _taken.add(index);
        if (_absorbed()) return;
        applySlow(1 - RallyRules.coneSpeedLoss, RallyRules.coneSeconds);
    }
  }

  void _checkRabbit(double time) {
    final k = _world.rabbit.activeIndexAt(time);
    if (k == null || k == _lastRabbitHit) return;
    final track = _world.track;
    var delta = (track.nearestProgress(car.x, car.y) - track.rabbitProgress) % track.length;
    if (delta > track.length / 2) delta -= track.length;
    if (delta.abs() >= RallyRules.rabbitHitHalfLengthTiles * _world.carSize) return;
    _lastRabbitHit = k;
    if (_absorbed()) return;
    applySlow(1 - RallyRules.rabbitSpeedLoss, RallyRules.rabbitSeconds);
  }

  /// A shield takes the hit and pops. Walls never call this.
  bool _absorbed() {
    if (!car.hasShield) return false;
    car.hasShield = false;
    return true;
  }
}
