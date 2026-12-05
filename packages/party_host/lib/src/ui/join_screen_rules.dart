part of 'join_screen.dart';

/// The buttons a phone never shows on this screen.
const _hidden = {
  ControllerButton.x,
  ControllerButton.y,
  ControllerButton.lb,
  ControllerButton.rb,
  ControllerButton.select,
};

/// The labels of the buttons on the join screen, before joining.
const _joinLabels = {
  ControllerButton.a: HostText.join,
  ControllerButton.b: HostText.back,
  ControllerButton.start: HostText.start,
};

/// The labels once joined: A or Start begins the match, B leaves the side.
const _joinedLabels = {
  ControllerButton.a: HostText.start,
  ControllerButton.b: HostText.leave,
  ControllerButton.start: HostText.start,
};

/// The buttons on the join screen, before joining.
final joinLayout = GameLayoutMessage(labels: _joinLabels, hidden: _hidden);

/// The buttons once joined: A or Start begins the match, B leaves the side.
final joinedLayout = GameLayoutMessage(labels: _joinedLabels, hidden: _hidden);

/// The players on one side by default: Shape Race seats two a side until the
/// maxPerSide setting says more (up to 4, limited by the level).
const defaultMaxPerSide = 2;

/// The join screen's gaps, in frame px: under the hint, and between the lines
/// under the sides.
const _hintGapPx = ToySizes.space16;
const _lineGapPx = ToySizes.space8;

/// The least a frame screen's body is tall, in frame px: DESIGN section 1
/// rule 7 keeps the stage at 960x540, and the header and footer take 148 of
/// it, so the body the screen fills is at least this tall. A narrower body is
/// one a host has drawn outside the frame.
const _frameBodyFloorPx = 392.0;

/// Where a joining player goes: the side with fewer players (left on a
/// tie), or null when both are full at [cap] a side.
PuzzleSide? sideForNewPlayer(Map<String, PuzzleSide> teams, {int cap = defaultMaxPerSide}) {
  final left = teams.values.where((s) => s == PuzzleSide.left).length;
  final right = teams.length - left;
  if (left >= cap && right >= cap) return null;
  if (left >= cap) return PuzzleSide.right;
  if (right >= cap) return PuzzleSide.left;
  return right < left ? PuzzleSide.right : PuzzleSide.left;
}

/// The format the joined players make: [HostText.formatName]'s words (M13 3b:
/// the screen's texts moved to the string table).
String formatName(MatchFormat format) => HostText.formatName(format);
