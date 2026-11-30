/// The steps of the TV's stop reveal: the board before the stop, then one built tile at a time, round-robin by seat,
/// with the overtakes the tiles make.
library;

import 'dart:math';

import 'art/city_scene.dart';
import 'board.dart';
import 'stop_cards.dart';

/// How long the reveal waits before its first tile, in ms: the board before the stop is seen first.
const revealStartMs = 400;

/// How long each built tile holds on the map, in ms.
const revealStepMs = 600;

/// The extra time an overtake tile holds on the map, in ms, so the callout pill can be read.
const revealOvertakeExtraMs = 900;

/// How long the map rests after the last tile, in ms, before the reveal moves on.
const revealSettleMs = 2000;

/// The longest the reveal may hold, in ms: a longer reveal is cut to this, so a night never stalls on one stop.
const revealCapMs = 20000;

/// One built tile of the reveal: the [frame] the map draws, the [playerId] whose tile it is, the [passedId] rival the
/// builder now leads (null when the tile passes no one), and whether this is the [isLast] step.
final class RevealStep {
  /// Creates a step of the reveal.
  const RevealStep({required this.frame, required this.playerId, required this.passedId, required this.isLast});

  /// The board this step draws.
  final CitySnapshot frame;

  /// The player whose tile this step adds.
  final String playerId;

  /// The rival whose road this tile takes the lead over, or null when it passes no one.
  final String? passedId;

  /// Whether this is the last step, whose [frame] is the board after the stop.
  final bool isLast;
}

/// The steps that reveal the stop from [before] to [after]: one tile per step, each seat's next tile in turn in
/// seat order, until every build of [reveal] is shown. The first frame has the builder's road one tile higher than
/// [before]; the last frame is [after] itself. A stop with no builds has no steps.
List<RevealStep> revealSteps({
  required CitySnapshot before,
  required CitySnapshot after,
  required List<StopReveal> reveal,
}) {
  final pending = {for (final r in reveal) r.playerId: r.builds};
  final order = _tilesInOrder(before.tokens, pending);
  final built = Map<String, int>.of(before.tilesBuilt);
  final steps = <RevealStep>[];
  for (var i = 0; i < order.length; i++) {
    final builder = order[i];
    final passedId = _passedId(before.tokens, builder, built);
    built[builder.roadId] = (built[builder.roadId] ?? 0) + 1;
    final isLast = i == order.length - 1;
    final frame = isLast ? after : _frame(before, built);
    steps.add(RevealStep(frame: frame, playerId: builder.playerId, passedId: passedId, isLast: isLast));
  }
  return steps;
}

/// How long the reveal holds, in ms, for [steps]: the start, a step per tile, the extra time of each overtake, and the
/// settle, cut to [revealCapMs].
int revealHoldFor(List<RevealStep> steps) {
  final overtakes = steps.where((step) => step.passedId != null).length;
  final holdMs = revealStartMs + steps.length * revealStepMs + overtakes * revealOvertakeExtraMs + revealSettleMs;
  return min(holdMs, revealCapMs);
}

/// The tokens that build, one entry per tile: each round takes one tile from every seat still to build, in token order.
List<Token> _tilesInOrder(List<Token> tokens, Map<String, int> pending) {
  final rounds = pending.values.fold(0, max);
  return [
    for (var round = 0; round < rounds; round++)
      for (final token in tokens)
        if ((pending[token.playerId] ?? 0) > round) token,
  ];
}

/// The first rival, in token order, whose road the builder's next tile takes the lead over: its lead was above 0 and at
/// least the builder's lead before the tile, and is less than the builder's lead after it. A tie the tile does not
/// break is no pass, and a rival still level at 0 is never passed: a seat's first tile overtakes nobody.
String? _passedId(List<Token> tokens, Token builder, Map<String, int> built) {
  final leadBefore = built[builder.roadId] ?? 0;
  final leadAfter = leadBefore + 1;
  for (final rival in tokens) {
    if (rival.playerId == builder.playerId) continue;
    final rivalLead = built[rival.roadId] ?? 0;
    if (rivalLead > 0 && rivalLead >= leadBefore && rivalLead < leadAfter) return rival.playerId;
  }
  return null;
}

/// The board of a step: [before]'s tokens, bolts and roads, with the tiles of [built].
CitySnapshot _frame(CitySnapshot before, Map<String, int> built) => CitySnapshot(
  board: before.board,
  rules: before.rules,
  tilesBuilt: Map<String, int>.of(built),
  tokens: before.tokens,
  bolts: before.bolts,
  hasRoadworks: before.hasRoadworks,
);
