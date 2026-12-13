import 'dart:math' as math;

import 'rally_rules.dart';
import 'rally_track.dart';
import 'steer.dart';
import 'steering_help.dart';

/// One mutable sim car. Positions are in tiles, heading in radians (0 points
/// right, positive turns clockwise on screen because y grows down).
class RallyCar {
  RallyCar({
    required this.id,
    required this.x,
    required this.y,
    required this.heading,
    this.speed = RallyRules.cruiseTilesPerSecond,
  });

  final String id;
  double x;
  double y;
  double heading;
  double speed;

  /// Outside slow factor (puddles, cones later); 1 means none.
  double speedScale = 1;

  // Steer ramp.
  Steer _held = Steer.none;
  double _heldSeconds = 0;

  // Drift.
  Steer _driftDir = Steer.none;
  double _driftSeconds = 0;

  // Boost.
  double boostRemaining = 0;
  double boostFactor = RallyRules.boostSpeedFactor;

  /// How fast drift time counts toward the tiers (1, or the catch-up factor).
  double driftChargeFactor = 1;

  // Items (the state is kept by RallyCarItems).
  int bolts = 0;
  int boltsThisLap = 0;
  bool hasShield = false;

  /// Laps finished; lap counting arrives with the race rules.
  int lapsCompleted = 0;

  // Walls.
  double _wallSlowRemaining = 0;

  /// Race distance in tiles: progress plus whole laps. Before the first lap a
  /// car behind the line counts as negative progress, not almost a full lap.
  double raceDistance(RallyTrack track) {
    var p = track.nearestProgress(x, y);
    if (lapsCompleted == 0 && p > track.length / 2) p -= track.length;
    return p + lapsCompleted * track.length;
  }

  /// True when the last step pushed the car back onto the road.
  bool bumped = false;

  bool get drifting => _driftDir != Steer.none;
  Steer get driftDirection => _driftDir;
  double get driftSeconds => _driftSeconds;

  /// 0 before tier 1, then 1 from 0.5 s of drift, 2 from 1.2 s.
  int get driftTier {
    if (!drifting) return 0;
    if (_driftSeconds >= RallyRules.driftTier2Seconds) return 2;
    if (_driftSeconds >= RallyRules.driftTier1Seconds) return 1;
    return 0;
  }

  /// How far the nose points into the corner while drifting, in radians.
  double get driftNoseOffset => drifting ? _driftDir.sign * RallyRules.driftNoseDegrees * math.pi / 180 : 0;

  /// Turn-rate share (0.6 to 1) the car would use this tick if told [steer].
  double steerFactor(Steer steer) {
    final held = steer == _held ? _heldSeconds : 0.0;
    final t = (held / RallyRules.steerRampSeconds).clamp(0.0, 1.0);
    return RallyRules.steerRampStartFactor + (1 - RallyRules.steerRampStartFactor) * t;
  }

  /// Starts or extends a boost. Boosts never stack: the longer one wins.
  void grantBoost(double seconds) {
    boostRemaining = math.max(boostRemaining, seconds);
    boostFactor = RallyRules.boostSpeedFactor;
  }

  /// Advances the car by [dt] seconds.
  void step(double dt, Steer steer, RallyTrack track, [SteeringHelp help = SteeringHelp.light]) {
    final bumpedLast = bumped;
    bumped = false;
    if (boostRemaining > 0) boostRemaining = math.max(0, boostRemaining - dt);
    if (_wallSlowRemaining > 0) _wallSlowRemaining = math.max(0, _wallSlowRemaining - dt);

    _updateSteerAndDrift(dt, steer);
    _updateSpeed();
    _applySteering(dt, steer, track, help, bumpedLast);
    x += math.cos(heading) * speed * dt;
    y += math.sin(heading) * speed * dt;
    _handleWalls(track);
    if (bumped) {
      _wallSlowRemaining = RallyRules.wallSlowSeconds;
      _driftDir = Steer.none;
      _driftSeconds = 0;
      _updateSpeed();
    }
  }

  // Tracks the held direction, starts a drift, ends it on release.
  void _updateSteerAndDrift(double dt, Steer steer) {
    if (steer != _held) {
      if (drifting) _endDriftWithBoost();
      _held = steer;
      _heldSeconds = 0;
    }
  }

  void _endDriftWithBoost() {
    final seconds = switch (driftTier) {
      2 => RallyRules.driftReleaseBoostTier2Seconds,
      1 => RallyRules.driftReleaseBoostTier1Seconds,
      _ => 0.0,
    };
    _driftDir = Steer.none;
    _driftSeconds = 0;
    if (seconds > 0) grantBoost(seconds);
  }

  /// The one place steering turns into a heading change, including the
  /// steering help.
  void _applySteering(double dt, Steer steer, RallyTrack track, SteeringHelp help, bool bumpedLast) {
    if (help != SteeringHelp.off) _applyHelp(dt, steer, track, help, bumpedLast);
    if (steer == Steer.none) return;
    final factor = steerFactor(steer);
    final drift = drifting ? RallyRules.driftTurnRateFactor : 1.0;
    heading += steer.sign * RallyRules.steerRateRadPerSecond * factor * drift * dt;
    if (drifting) {
      _driftSeconds += dt * driftChargeFactor;
    }
    _heldSeconds += dt;
    if (!drifting &&
        _heldSeconds >= RallyRules.driftHoldSeconds &&
        speed > RallyRules.cruiseTilesPerSecond * RallyRules.driftMinSpeedFactor) {
      _driftDir = steer;
      _driftSeconds = 0;
    }
  }

  // Light and Strong: ease the heading toward the road tangent.
  void _applyHelp(double dt, Steer steer, RallyTrack track, SteeringHelp help, bool bumpedLast) {
    final scraping =
        bumpedLast || track.distanceToCenterline(x, y) >= track.roadWidth / 2 - RallyRules.wallScrapeMarginTiles;
    final double rate;
    if (scraping) {
      rate = RallyRules.lightWallTurnRateRadPerSecond;
    } else if (help == SteeringHelp.strong && steer == Steer.none) {
      rate = RallyRules.strongAlignRateRadPerSecond;
    } else {
      return;
    }
    final t = track.tangentAt(track.nearestProgress(x, y));
    var error = (math.atan2(t.dy, t.dx) - heading) % (2 * math.pi);
    if (error > math.pi) error -= 2 * math.pi;
    final maxTurn = rate * dt;
    heading += error.clamp(-maxTurn, maxTurn);
  }

  void _updateSpeed() {
    var s = RallyRules.cruiseTilesPerSecond * speedScale;
    if (boostRemaining > 0) s *= boostFactor;
    if (_wallSlowRemaining > 0) s *= 1 - RallyRules.wallSpeedLoss;
    speed = s;
  }

  // Pushes a car that left the road back to the road edge.
  void _handleWalls(RallyTrack track) {
    if (track.isOnRoad(x, y)) return;
    final p = track.nearestProgress(x, y);
    final c = track.pointAt(p);
    final dist = math.sqrt((x - c.dx) * (x - c.dx) + (y - c.dy) * (y - c.dy));
    if (dist <= 0) return;
    final edge = track.roadWidth / 2;
    x = c.dx + (x - c.dx) / dist * edge;
    y = c.dy + (y - c.dy) / dist * edge;
    bumped = true;
  }
}
