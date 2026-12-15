import 'rally_ranking.dart';
import 'rally_rules.dart';
import 'rally_track.dart';

/// Where the race is.
enum RallyPhase { countdown, racing, finished }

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
    this.finished = false,
    this.place = 0,
    this.dropped = false,
    this.kind = SlotKind.phone,
    this.driftCharge = 0,
    this.drifting = false,
  }) : takenItems = List.unmodifiable(takenItems);

  /// 0 at drift start, 1 from tier 2 on; 0 when not drifting.
  final double driftCharge;

  /// True while the car is drifting, from the first moment, before any tier.
  final bool drifting;

  /// True once the car has run all the laps.
  final bool finished;

  /// The place so far (1 is first); unique among the cars.
  final int place;

  /// A dropped phone, for information only: the car drives on by itself.
  final bool dropped;

  /// Phone or computer car.
  final SlotKind kind;

  final String id;
  final double x;
  final double y;
  final double heading;
  final double speed;
  final int driftTier;
  final double boostRemaining;

  /// Tiles along the loop, 0..track length.
  final double progress;

  /// Laps completed.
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
      other.driftCharge == driftCharge &&
      other.drifting == drifting &&
      other.boostRemaining == boostRemaining &&
      other.progress == progress &&
      other.lap == lap &&
      other.finished == finished &&
      other.place == place &&
      other.dropped == dropped &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(
    id,
    x,
    y,
    heading,
    speed,
    driftTier,
    Object.hash(driftCharge, drifting),
    boostRemaining,
    progress,
    lap,
    bolts,
    boltsThisLap,
    hasShield,
    slowFactor,
    slowRemaining,
    Object.hashAll(takenItems),
    finished,
    place,
    dropped,
    kind,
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
    this.phase = RallyPhase.racing,
    this.countdownRemaining = 0,
    this.laps = RallyRules.lapsNormal,
    this.carSize = 1.0,
    this.lastCallRemaining = 0,
  }) : cars = List.unmodifiable(cars);

  final RallyTrack track;
  final double time;

  final RallyPhase phase;

  /// Seconds of the start countdown left; 0 once the race runs.
  final double countdownRemaining;

  /// Laps in the race.
  final int laps;

  /// The Car size setting, 1 to 0.5 (1 is the usual size).
  final double carSize;

  /// Seconds of the last call left; 0 when it has not started or has ended.
  final double lastCallRemaining;

  bool get raceOver => phase == RallyPhase.finished;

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
        other.phase != phase ||
        other.countdownRemaining != countdownRemaining ||
        other.laps != laps ||
        other.carSize != carSize ||
        other.lastCallRemaining != lastCallRemaining ||
        other.cars.length != cars.length) {
      return false;
    }
    for (var i = 0; i < cars.length; i++) {
      if (other.cars[i] != cars[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    track,
    time,
    rabbitWarningRemaining,
    rabbitActive,
    phase,
    countdownRemaining,
    laps,
    carSize,
    lastCallRemaining,
    Object.hashAll(cars),
  );
}
