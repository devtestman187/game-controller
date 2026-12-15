import 'dart:math' as math;

import 'rally_rules.dart';
import 'rally_track.dart';
import 'steer.dart';
import 'steering_help.dart';

/// Moments a car lives through that the game may react to (feedback, sound).
/// Each is listed once, on the step it happens.
enum RallyCarEvent { driftTier1, driftTier2, releaseBoost, wallBump, padBoost }

/// One mutable sim car. Positions are in tiles, heading in radians (0 points
/// right, positive turns clockwise on screen because y grows down).
class RallyCar {
  RallyCar({required this.id, required this.x, required this.y, required this.heading, double cruiseFactor = 1})
    : cruise = RallyRules.cruiseTilesPerSecond * cruiseFactor,
      speed = RallyRules.cruiseTilesPerSecond * cruiseFactor;

  final String id;

  /// This car's cruise speed in tiles a second: the usual one times the race's
  /// car speed setting. Items slow it through [speedScale], never through this.
  final double cruise;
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

  /// How soon a drift starts and reaches tier 1 (the night's Drift setting; the sim sets it).
  DriftTiming driftTiming = DriftTiming.normal;

  // Items (the state is kept by RallyCarItems).
  int bolts = 0;
  int boltsThisLap = 0;
  bool hasShield = false;

  /// Laps finished (set by [trackDistance] while a race runs).
  int lapsCompleted = 0;

  /// True once the car has run all the laps of the race.
  bool finished = false;

  // Walls.
  double _wallSlowRemaining = 0;

  // Distance followed along the loop, with no wrap at the line.
  double? _tracked;
  double _maxTracked = 0;

  /// Race distance in tiles: progress plus whole laps. Once [trackDistance]
  /// has run it is the followed distance; before that, a car behind the line
  /// counts as negative progress, not almost a full lap.
  double raceDistance(RallyTrack track) {
    final tracked = _tracked;
    if (tracked != null) return tracked;
    var p = track.nearestProgress(x, y);
    if (lapsCompleted == 0 && p > track.length / 2) p -= track.length;
    return p + lapsCompleted * track.length;
  }

  /// Follows the car along the loop and counts laps by the farthest distance
  /// it has reached, so going back and forth over the line never counts twice.
  /// Returns how many laps this call added.
  int trackDistance(RallyTrack track) {
    final prev = _tracked;
    final double next;
    if (prev == null) {
      next = raceDistance(track);
    } else {
      final len = track.length;
      var delta = track.nearestProgress(x, y) - (prev % len);
      if (delta > len / 2) delta -= len;
      if (delta < -len / 2) delta += len;
      next = prev + delta;
    }
    _tracked = next;
    if (prev == null || next > _maxTracked) _maxTracked = next;
    final laps = math.max(0, (_maxTracked / track.length).floor());
    final added = prev == null ? 0 : laps - lapsCompleted;
    lapsCompleted = laps;
    return added;
  }

  /// True when the last step pushed the car back onto the road.
  bool bumped = false;

  // Events of the current step (see [step]).
  final List<RallyCarEvent> _events = [];

  bool get drifting => _driftDir != Steer.none;
  Steer get driftDirection => _driftDir;
  double get driftSeconds => _driftSeconds;

  /// 0 before tier 1, then 1 from [DriftTiming.tier1Seconds] of drift, 2 from
  /// [RallyRules.driftTier2Seconds].
  int get driftTier {
    if (!drifting) return 0;
    if (_driftSeconds >= RallyRules.driftTier2Seconds) return 2;
    if (_driftSeconds >= driftTiming.tier1Seconds) return 1;
    return 0;
  }

  /// 0 at drift start, rising with the drift time to 1 at tier 2 (and held
  /// there); 0 when not drifting.
  double get driftCharge => drifting ? math.min(1.0, _driftSeconds / RallyRules.driftTier2Seconds) : 0;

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

  /// Advances the car by [dt] seconds. Returns the events of this step only
  /// (driftTier1, driftTier2, releaseBoost, wallBump); empty when none.
  List<RallyCarEvent> step(double dt, Steer steer, RallyTrack track, [SteeringHelp help = SteeringHelp.light]) {
    _events.clear();
    final bumpedLast = bumped;
    bumped = false;
    if (boostRemaining > 0) boostRemaining = math.max(0, boostRemaining - dt);
    if (_wallSlowRemaining > 0) _wallSlowRemaining = math.max(0, _wallSlowRemaining - dt);

    final tierBefore = driftTier;
    _updateSteerAndDrift(dt, steer);
    _updateSpeed();
    _applySteering(dt, steer, track, help, bumpedLast);
    _noteDriftTiers(tierBefore);
    x += math.cos(heading) * speed * dt;
    y += math.sin(heading) * speed * dt;
    _handleWalls(track);
    if (bumped) {
      _events.add(RallyCarEvent.wallBump);
      _wallSlowRemaining = RallyRules.wallSlowSeconds;
      _driftDir = Steer.none;
      _driftSeconds = 0;
      _updateSpeed();
    }
    return List.unmodifiable(_events);
  }

  // Lists each drift tier the drift reached during this step.
  void _noteDriftTiers(int tierBefore) {
    final now = driftTier;
    if (tierBefore < 1 && now >= 1) _events.add(RallyCarEvent.driftTier1);
    if (tierBefore < 2 && now >= 2) _events.add(RallyCarEvent.driftTier2);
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
    if (seconds > 0) {
      grantBoost(seconds);
      _events.add(RallyCarEvent.releaseBoost);
    }
  }

  /// The one place steering turns into a heading change, including the
  /// steering help.
  void _applySteering(double dt, Steer steer, RallyTrack track, SteeringHelp help, bool bumpedLast) {
    if (help != SteeringHelp.off) _applyHelp(dt, steer, track, help, bumpedLast);
    if (steer == Steer.none) return;
    final factor = steerFactor(steer);
    final drift = drifting ? RallyRules.driftTurnRateFactor : 1.0;
    heading += steer.sign * RallyRules.steerRateRadPerSecond * _turnScale * factor * drift * dt;
    if (drifting) {
      _driftSeconds += dt * _turnScale * driftChargeFactor;
    }
    _heldSeconds += dt * _turnScale;
    if (!drifting && _heldSeconds >= driftTiming.holdSeconds && speed > cruise * RallyRules.driftMinSpeedFactor) {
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
    final maxTurn = rate * _turnScale * dt;
    heading += error.clamp(-maxTurn, maxTurn);
  }

  // Turn rates grow with the car speed setting, so corners keep their shape (1 at the usual speed).
  double get _turnScale => cruise / RallyRules.cruiseTilesPerSecond;

  void _updateSpeed() {
    var s = cruise * speedScale;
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
