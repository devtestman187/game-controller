/// How much the game helps a player stay on the road.
enum SteeringHelp {
  /// Walls only slow a car.
  off,

  /// A car scraping a wall is turned back along the road (the default).
  light,

  /// Like [light], and with no steering held the car slowly lines up with
  /// the road (the Kids default).
  strong,
}
