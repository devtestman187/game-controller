/// What a car is told to do this tick. The sim never knows where it comes from.
enum Steer {
  left,
  none,
  right;

  /// -1, 0 or 1.
  int get sign => switch (this) {
    Steer.left => -1,
    Steer.none => 0,
    Steer.right => 1,
  };

  /// Maps a gamepad dx (any int) to a steer: below 0 is left, above 0 is right.
  static Steer fromDx(int dx) => dx < 0
      ? Steer.left
      : dx > 0
      ? Steer.right
      : Steer.none;
}
