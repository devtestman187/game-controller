import 'rally_track.dart';

/// What a player can see of one car. An immutable snapshot.
class RallyCarView {
  RallyCarView({
    required this.id,
    required this.x,
    required this.y,
    required this.heading,
    required this.speed,
    required this.driftTier,
    required this.boostRemaining,
    required this.progress,
    required this.lap,
    this.bolts = 0,
    this.boltsThisLap = 0,
    this.hasShield = false,
    this.slowFactor = 1,
    this.slowRemaining = 0,
    List<int> takenItems = const [],
  }) : takenItems = List.unmodifiable(takenItems);

  final String id;
  final double x;
  final double y;
  final double heading;
  final double speed;
  final int driftTier;
  final double boostRemaining;

  /// Tiles along the loop, 0..track length.
  final double progress;

  /// Laps completed (always 0 until laps are counted).
  final int lap;

  /// Bolts taken in the whole race, and this lap.
  final int bolts;
  final int boltsThisLap;
  final bool hasShield;

  /// The slow in force (1 when none) and its time left.
  final double slowFactor;
  final double slowRemaining;

  /// Indexes (track item order) of the bolts, shields and cones this car has
  /// taken this lap; sorted, unmodifiable.
  final List<int> takenItems;

  @override
  bool operator ==(Object other) =>
      other is RallyCarView &&
      other.bolts == bolts &&
      other.boltsThisLap == boltsThisLap &&
      other.hasShield == hasShield &&
      other.slowFactor == slowFactor &&
      other.slowRemaining == slowRemaining &&
      other.takenItems.length == takenItems.length &&
      Iterable<int>.generate(takenItems.length).every((i) => other.takenItems[i] == takenItems[i]) &&
      other.id == id &&
      other.x == x &&
      other.y == y &&
      other.heading == heading &&
      other.speed == speed &&
      other.driftTier == driftTier &&
      other.boostRemaining == boostRemaining &&
      other.progress == progress &&
      other.lap == lap;

  @override
  int get hashCode => Object.hash(
    id,
    x,
    y,
    heading,
    speed,
    driftTier,
    boostRemaining,
    progress,
    lap,
    bolts,
    boltsThisLap,
    hasShield,
    slowFactor,
    slowRemaining,
    Object.hashAll(takenItems),
  );

  @override
  String toString() => 'RallyCarView($id, x: $x, y: $y, heading: $heading, speed: $speed)';
}

/// Read-only state of a race for drawing: the track, the time and the cars.
class RallyView {
  RallyView({
    required this.track,
    required this.time,
    required List<RallyCarView> cars,
    this.rabbitWarningRemaining = 0,
    this.rabbitActive = false,
  }) : cars = List.unmodifiable(cars);

  final RallyTrack track;
  final double time;

  /// Seconds until the rabbit crosses, while it is warned; else 0.
  final double rabbitWarningRemaining;

  /// True while the rabbit is crossing.
  final bool rabbitActive;

  bool get rabbitWarning => rabbitWarningRemaining > 0;

  /// Where along the loop the rabbit crosses.
  double get rabbitProgress => track.rabbitProgress;

  /// Unmodifiable, in slot order.
  final List<RallyCarView> cars;

  @override
  bool operator ==(Object other) {
    if (other is! RallyView ||
        other.track != track ||
        other.time != time ||
        other.rabbitWarningRemaining != rabbitWarningRemaining ||
        other.rabbitActive != rabbitActive ||
        other.cars.length != cars.length) {
      return false;
    }
    for (var i = 0; i < cars.length; i++) {
      if (other.cars[i] != cars[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(track, time, rabbitWarningRemaining, rabbitActive, Object.hashAll(cars));
}
