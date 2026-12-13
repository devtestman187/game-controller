/// Plain data types for a Wind-Up Rally track. No Flutter, no dart:ui.
library;

/// A tile on the board. x grows right, y grows down.
class RallyTile {
  const RallyTile(this.x, this.y);

  final int x;
  final int y;

  @override
  bool operator ==(Object other) => other is RallyTile && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'RallyTile($x, $y)';
}

/// A point or direction in tile units (a tile center is at tile + 0.5).
class RallyVec {
  const RallyVec(this.dx, this.dy);

  final double dx;
  final double dy;

  @override
  String toString() => 'RallyVec($dx, $dy)';
}

enum RallyItemKind { pad, bolt, shield, puddle, cone }

/// An item on the road. [progress] is tiles of arc length along the centerline;
/// [lateral] is the offset to the right of the heading, in tiles (the road is 2
/// wide, so -1..1).
class RallyItemSpec {
  const RallyItemSpec(this.kind, this.progress, [this.lateral = 0]);

  final RallyItemKind kind;
  final double progress;
  final double lateral;
}

enum RallyTurn { left, right }

/// One corner and its racing line: where the CPU hook may drift it and for how
/// long. [gentle] marks a wide corner that a long drift can take. [progress] is
/// the arc length at the apex.
class RallyCorner {
  const RallyCorner({
    required this.progress,
    required this.turn,
    required this.driftAllowed,
    required this.holdSeconds,
    this.gentle = false,
  });

  final double progress;
  final RallyTurn turn;

  /// The racing line may drift this corner.
  final bool driftAllowed;

  /// How long the racing line holds the drift, in seconds (0 when not allowed).
  final double holdSeconds;
  final bool gentle;
}
