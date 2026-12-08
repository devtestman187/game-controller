part of 'view.dart';

/// The smallest a worker's body is drawn across on a phone, in millimetres
/// (design 5a), so its face reads at arm's length.
const _minBodyMm = 7.0;

/// Where the body's middle sits from the point it stands on, in body radii, so
/// its feet show under it.
const _standShare = PuzzleGame.workerStandShare;

/// How far a worker's ink can reach from its body's middle, in body radii: as
/// tall as the tallest accessory (design 5b's cap, 1.9) stretched by the
/// largest squash (1.13), plus the hop (0.18), a lean's tilt and the look's
/// ink. A body kept this far inside the field is drawn whole (design 5a rule
/// 4); it is the body's largest reach all round, so a worker at the field's
/// left edge is a little further in than its ink is wide.
const _inkShare = 2.5;

/// How thick a thin mark of a worker's is against the look's ink: the edge of a
/// sweat drop, which an outline's own width would swamp.
const _thinInkShare = 0.75;

/// The arms' shares of the body's radius: how thick their ink edge is, how
/// thick the player's colour inside it is, how big a mitten hand is, how far it
/// is outlined in ink, and how far an arm bows out between shoulder and hand.
const _armInkShare = 0.42;
const _armColourShare = 0.22;
const _handShare = 0.2;
const _handInkShare = 0.6;
const _armBowShare = 0.22;

/// Where a shoulder sits on the body, in body radii from its middle.
const _shoulderShare = workerShoulderShare;

/// A foot's oval is [footWideShare] by [footTallShare] of the body's diameter
/// (worker_pose.dart); this is how thick its ink edge is against the look's.
const _footInkShare = 0.5;

/// How far a mitten's colour is lightened toward the paper, so it reads as a
/// mitten on the player's colour.
const _handLighten = 0.35;

/// A sweat drop's size and where it flies, in body radii from the middle.
const _sweatShare = 0.14;
const _sweatAtShare = Offset(0.62, -0.72);

/// The worker's body radius in the painter's units: [PuzzleGame.pickupReach]
/// (design 5a: 1.3 times the dot), which the rules reach for a piece with, so
/// the drawn body and the reach agree; or, on a phone that knows its
/// [pxPerMm], as big as [_minBodyMm] across in that screen's pixels, whichever
/// is bigger.
double _workerRadius(double px, double? pxPerMm) {
  final body = PuzzleGame.pickupReach;
  if (pxPerMm == null || px <= 0) return body;
  return max(body, _minBodyMm / 2 * pxPerMm / px);
}

/// Draws every player of [snapshot] as the worker (design 5a), where M12 drew a
/// dot: the pose the board's moments give it, its character's body colour and
/// accessory (design 5b) and its face. A view with no [workers] draws everyone
/// standing empty-handed.
extension _WorkerPaint on PuzzlePainter {
  void _paintWorkers(Canvas canvas, PuzzleSnapshot snapshot, double px) {
    final radius = _workerRadius(px, pxPerMm);
    // How a worker is drawn here, for keeping it inside the field (design 5a
    // rule 4): the field it is clipped to, its stand, and its ink's reach.
    final fit = (inside: Offset.zero & field.size, stand: _standShare * radius, ink: _inkShare * radius);
    for (final p in snapshot.players) {
      // The character the host chose for the player (M16 identity), or the one
      // their number gives when there is none (a local player, Robo, an old
      // host), so every worker is a character and never a number.
      final character = characters[p.number] ?? ToyCharacter.forPlayer(p.number);
      final pose =
          workers?.poseOf(board, p.number, nowMs, effects: look.effects, fit: fit) ?? WorkerPose.on(Offset(p.x, p.y));
      _worker(canvas, pose, character: character, radius: radius, px: px, look: look);
    }
  }
}

/// One worker (design 5a): its noodle arms and mitten hands, its round body in
/// its character's colour with its accessory on top (design 5b), and its face —
/// leaning about the point it stands on, squashed about its middle, and moved
/// by the moment's hop or shake.
void _worker(
  Canvas canvas,
  WorkerPose pose, {
  required ToyCharacter character,
  required double radius,
  required double px,
  required ToyLook look,
}) {
  final colours = look.colors;
  final ink = look.sizes.outlineWidth / px;
  final colour = character.colourIn(colours);
  final motion = pose.away * _standShare + pose.motion;
  canvas
    ..save()
    ..translate(pose.at.dx + pose.slide.dx, pose.at.dy + pose.slide.dy);
  if (pose.leanDeg != 0) canvas.rotate(pose.leanDeg * pi / 180);
  canvas
    ..save()
    ..translate(motion.dx * radius, motion.dy * radius)
    ..scale(pose.squash.x, pose.squash.y);
  _workerArms(canvas, pose.hands, radius, ink, colour, colours);
  toyShape(
    canvas,
    Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: radius)),
    colour,
    ToyShapeStyle(ink: colours.ink, outlineWidth: ink, shadowOffset: ToySizes.shadowOffset / px),
    shade: look.shade,
  );
  paintToyFace(canvas, pose.face, Offset.zero, radius, ink, colours, look: pose.look);
  // The accessory is drawn inside the body's own turn, squash and hop, so it
  // moves with the body, and tilts with the bob it lags behind (design 5b, 5a).
  paintAccessory(canvas, character.accessory, Offset.zero, radius, colour, look, tiltDeg: pose.tiltDeg);
  if (pose.sweat) {
    final at = _sweatAtShare * radius;
    canvas
      ..drawCircle(at, radius * _sweatShare, Paint()..color = colours.paper)
      ..drawCircle(at, radius * _sweatShare, _stroke(ink * _thinInkShare, colours.ink));
  }
  // The feet are drawn after the body, and outside its bob and its squash: they
  // are on the ground (design 5a), poking out below it, and out of its shadow.
  canvas.restore();
  _workerFeet(canvas, pose, radius, ink, colour, colours);
  canvas.restore();
}

/// The feet under the body (design 5a): two small ovals in the body's colour
/// darkened by the shade mix, with the ink edge, where the pose puts them — side
/// by side standing, the two swinging opposite ways and the one in the air
/// lifted while it walks.
void _workerFeet(Canvas canvas, WorkerPose pose, double radius, double ink, Color colour, ToyColors colours) {
  final shade = toyShadeOf(colour);
  final edge = _stroke(ink * _footInkShare, colours.ink);
  final under = pose.away * _standShare;
  for (final foot in [pose.feet.left, pose.feet.right]) {
    final centre = (under + foot.at) * radius + Offset(0, -foot.lift * radius);
    final oval = Rect.fromCenter(center: centre, width: radius * 2 * footWideShare, height: radius * 2 * footTallShare);
    canvas
      ..drawOval(oval, Paint()..color = shade)
      ..drawOval(oval, edge);
  }
}

/// The noodle arms from the body's shoulders to its mitten hands, and the hands
/// themselves: an ink stroke with the player's colour inside it and a mitten on
/// the end, as the design's mock-up draws them (design 5a).
void _workerArms(Canvas canvas, WorkerHands hands, double radius, double ink, Color colour, ToyColors colours) {
  final shoulders = [_shoulderShare * radius, Offset(-_shoulderShare.dx, _shoulderShare.dy) * radius];
  final mittens = [hands.left * radius, hands.right * radius];
  for (final (i, hand) in mittens.indexed) {
    final shoulder = shoulders[i];
    final bow = (shoulder + hand) / 2 + Offset(-(hand.dy - shoulder.dy), hand.dx - shoulder.dx) * _armBowShare;
    final path = Path()
      ..moveTo(shoulder.dx, shoulder.dy)
      ..quadraticBezierTo(bow.dx, bow.dy, hand.dx, hand.dy);
    canvas
      ..drawPath(path, _stroke(radius * _armInkShare, colours.ink))
      ..drawPath(path, _stroke(radius * _armColourShare, colour));
    final mitten = Color.lerp(colour, colours.paper, _handLighten)!;
    canvas
      ..drawCircle(hand, radius * _handShare, Paint()..color = mitten)
      ..drawCircle(hand, radius * _handShare, _stroke(ink * _handInkShare, colours.ink));
  }
}

/// A stroke of [width] in [colour], its ends and corners round.
Paint _stroke(double width, Color colour) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width
  ..color = colour;
