/// Every Wind-Up Rally rule number lives here, with its unit in the name.
/// Batch 5 tunes these; no other file hard-codes a rule number.
abstract final class RallyRules {
  // Board and road.
  static const int boardTiles = 14;
  static const double roadWidthTiles = 2;

  // Speed.
  static const double cruiseTilesPerSecond = 1.4;

  /// A boost multiplies cruise speed by this (+50%).
  static const double boostSpeedFactor = 1.5;

  // Steering.
  /// The steer rate starts at this share of full when a turn begins...
  static const double steerRampStartFactor = 0.6;

  /// ...and reaches full after this long.
  static const double steerRampSeconds = 0.3;

  /// Full turn rate of the car, radians per second.
  static const double steerRateRadPerSecond = 2;

  // Drift.
  /// A drifting car turns wider than a gripping one, so level 2 comes before a 90-degree corner's exit.
  static const double driftTurnRateFactor = 0.4;

  /// Steer held this long above the speed share below starts a drift.
  static const double driftHoldSeconds = 0.3;
  static const double driftMinSpeedFactor = 0.6;
  static const double driftTier1Seconds = 0.3;
  static const double driftTier2Seconds = 1.2;
  static const double driftReleaseBoostTier1Seconds = 0.6;
  static const double driftReleaseBoostTier2Seconds = 1.2;

  /// How far the nose points into the turn while drifting.
  static const double driftNoseDegrees = 25;

  // Walls.
  static const double wallSpeedLoss = 0.15;

  /// How long the wall speed loss lasts before the car is back to normal.
  static const double wallSlowSeconds = 0.5;

  // Steering help.
  /// Light and Strong: a wall-scraping car turns back toward the road at this
  /// rate. It beats the steer rate, so holding into a wall cannot stay stuck.
  static const double lightWallTurnRateRadPerSecond = 3;

  /// Strong: with no steering held the heading eases toward the road at this rate.
  static const double strongAlignRateRadPerSecond = 0.6;

  /// A car this close to the road edge (or bumped last tick) counts as scraping.
  static const double wallScrapeMarginTiles = 0.05;

  // Start grid: two lanes behind progress 0.
  static const double gridLaneOffsetTiles = 0.4;
  static const double gridFirstRowTiles = 0.5;
  static const double gridRowSpacingTiles = 0.8;

  // Items.
  static const double padBoostSeconds = 1.5;
  static const int boltsPerBoost = 3;
  static const double boltBoostSeconds = 0.8;
  static const double puddleSpeedLoss = 0.4;
  static const double puddleSeconds = 1;

  /// While drifting a puddle costs this share of its normal loss.
  static const double puddleDriftingFactor = 0.5;
  static const double coneSpeedLoss = 0.25;
  static const double coneSeconds = 0.6;
  static const double rabbitSpeedLoss = 0.25;
  static const double rabbitSeconds = 0.6;
  static const double rabbitPeriodSeconds = 12;
  static const double rabbitWarnSeconds = 1.5;

  /// How long one rabbit crossing lasts.
  static const double rabbitCrossSeconds = 0.8;

  /// A car this close (along the road) to the rabbit's spot is hit by it.
  static const double rabbitHitHalfLengthTiles = 0.4;

  /// A car this close to an item (tiles) picks it up or hits it.
  static const double itemPickupRadiusTiles = 0.4;

  /// Light catch-up: the back half sees a shield from this far.
  static const double shieldPickupRadiusBackHalfTiles = 0.8;

  // Soft car contact.
  /// Half the width of a car; cars closer than twice this overlap.
  static const double carRadiusTiles = 0.15;

  /// Share of an overlap removed per step (split between the two cars).
  static const double contactSeparationShare = 0.5;

  // Race.
  static const int lapsNormal = 5;
  static const int lapsKids = 3;
  static const int countdownSeconds = 3;
  static const int lastCallSeconds = 20;

  /// Multiplied by the night's timer scale.
  static const int hardStopSeconds = 150;

  // Catch-up (Light): the back half charges drift faster.
  static const double catchUpChargeFactor = 1.25;
}

/// How soon a drift starts and how soon its first tier comes (the night's Drift
/// setting). Tier 2 and the release boosts are the same for every choice.
enum DriftTiming {
  /// A drift starts after a 0.2 s hold; tier 1 comes at 0.25 s of drift.
  quick(0.2, 0.25),

  /// Today's numbers, and the default for everyone.
  normal(RallyRules.driftHoldSeconds, RallyRules.driftTier1Seconds),

  /// A drift starts after a 0.45 s hold; tier 1 comes at 0.5 s of drift.
  slow(0.45, 0.5);

  const DriftTiming(this.holdSeconds, this.tier1Seconds);

  /// Steer held this long (above the speed share) starts a drift.
  final double holdSeconds;

  /// Drift time that reaches tier 1.
  final double tier1Seconds;
}
