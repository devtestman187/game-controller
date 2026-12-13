import 'rally_track.dart';

/// What a player can see of one car. An immutable snapshot.
class RallyCarView {
  const RallyCarView({
    required this.id,
    required this.x,
    required this.y,
    required this.heading,
    required this.speed,
    required this.driftTier,
    required this.boostRemaining,
    required this.progress,
    required this.lap,
  });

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

  @override
  bool operator ==(Object other) =>
      other is RallyCarView &&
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
  int get hashCode => Object.hash(id, x, y, heading, speed, driftTier, boostRemaining, progress, lap);

  @override
  String toString() => 'RallyCarView($id, x: $x, y: $y, heading: $heading, speed: $speed)';
}

/// Read-only state of a race for drawing: the track, the time and the cars.
class RallyView {
  RallyView({required this.track, required this.time, required List<RallyCarView> cars})
    : cars = List.unmodifiable(cars);

  final RallyTrack track;
  final double time;

  /// Unmodifiable, in slot order.
  final List<RallyCarView> cars;

  @override
  bool operator ==(Object other) {
    if (other is! RallyView || other.track != track || other.time != time || other.cars.length != cars.length) {
      return false;
    }
    for (var i = 0; i < cars.length; i++) {
      if (other.cars[i] != cars[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(track, time, Object.hashAll(cars));
}
