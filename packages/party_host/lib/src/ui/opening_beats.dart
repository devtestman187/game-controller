import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_map_view.dart';
import '../city/art/city_opening_layer.dart';
import '../city/art/city_scene.dart';
import '../city/art/city_slot_map.dart' show CitySlotOf;
import '../city/art/city_token_glide.dart';
import '../night/opening_plan.dart';
import '../text/opening_text.dart';
import 'opening_cards.dart';
import 'opening_scrim.dart' show openingLitCells;

/// What beat 4 draws over the whole frame: the plan, whether the host is a phone, and the city with its player colors.
/// The screen's default is the Bolts map ([openingBoltsMap]).
typedef OpeningBeatBuilder = Widget Function(
  BuildContext context,
  OpeningPlan plan, {
  required bool phone,
  required CitySnapshot snapshot,
  required bool daylight,
  CityColorOf? colorOf,
  CitySlotOf? slotOf,
});

/// How long one token takes to land in beat 2, and the time in the beat by which the last one has started.
const _landMs = 800;
const _landWindowMs = 4200;

/// How long the roads take to light in beat 3.
const _litMs = 3000;

/// The room the TV leaves under the map for its caption bar or card row, in frame px.
const openingTvBottomPx = 108.0;

/// The gap the overlays keep from the frame's edges, in frame px.
const openingEdgePx = 24.0;

/// When player [index] of [count] starts to land in beat 2, in ms from the beat's start: evenly over the window, the
/// first a moment in.
int _landStartMs(int index, int count) => count < 2 ? 300 : index * (_landWindowMs - _landMs) ~/ (count - 1);

/// The marks the map draws at [beatMs] ms into beat [beat] (0 to 2): nothing in beat 1; in beat 2 the tokens land one
/// by one in seat order, with a lead line from each tag when the roster fills lanes; from beat 3 everyone has landed
/// (landing 1.0) and the roads light in.
CityOpeningMarks openingMarks({
  required OpeningPlan plan,
  required int beat,
  required int beatMs,
  required String Function(String playerId) nameOf,
}) {
  if (beat == 0) return const CityOpeningMarks(leadLines: false);
  final landing = <String, double>{};
  for (var i = 0; i < plan.players.length; i++) {
    final progress = beat == 1 ? (beatMs - _landStartMs(i, plan.players.length)) / _landMs : 1.0;
    if (progress > 0) landing[plan.players[i].playerId] = math.min(1.0, progress);
  }
  return CityOpeningMarks(
    names: {for (final player in plan.players) player.playerId: nameOf(player.playerId)},
    details: plan.hasLanes ? {for (final player in plan.players) player.playerId: player.district} : const {},
    landing: landing,
    litProgress: beat < 2 ? 0 : math.min(1.0, beatMs / _litMs),
    leadLines: beat == 1 && plan.hasLanes,
  );
}

/// Beats 1 to 3: the whole map with the opening's marks, and the caption or cards of the beat. The map draws the
/// district names itself.
class OpeningMapBeat extends StatelessWidget {
  const OpeningMapBeat({
    super.key,
    required this.plan,
    required this.snapshot,
    required this.beat,
    required this.beatMs,
    required this.phone,
    required this.nameOf,
    this.colorOf,
    this.slotOf,
    this.captionEndPx = openingEdgePx,
    this.glideFrom = const {},
    this.glideMs = 0,
    this.spotlight = false,
    this.daylight = false,
  });

  /// Whether the map is a day board: the time of the coming game (game 0 at night start).
  final bool daylight;

  /// Whether a night scrim dims the map but the tiles this beat describes ([openingLitCells]), under the tokens, tags
  /// and lit roads. The recap leaves it off.
  final bool spotlight;

  /// The tiles the tokens stood on before the opening, by player id (the map lobby's Plaza spots). Each token that
  /// stands elsewhere glides from there to its own tile over the opening's first [cityTokenGlideMs] ms; empty leaves
  /// them where they are. Under reduced motion they are on their own tiles at once.
  final Map<String, CityTokenSpot> glideFrom;

  /// The milliseconds the opening has run, which times the glide.
  final int glideMs;

  final OpeningPlan plan;
  final CitySnapshot snapshot;

  /// How far the TV's caption bar stops short of the frame's right edge: the short version keeps its game and price
  /// there.
  final double captionEndPx;

  /// The beat showing, 0 to 2.
  final int beat;

  /// The milliseconds the beat has run.
  final int beatMs;

  /// Whether the host is a phone: one card or caption bottom left instead of a bar or a row along the bottom.
  final bool phone;

  final String Function(String playerId) nameOf;
  final CityColorOf? colorOf;

  /// The colour slot (1 to 6) each player chose, for the roads; null when none is chosen.
  final CitySlotOf? slotOf;

  @override
  Widget build(BuildContext context) {
    final marks = openingMarks(plan: plan, beat: beat, beatMs: beatMs, nameOf: nameOf);
    final gliding = glideFrom.isNotEmpty && glideMs < cityTokenGlideMs && !MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(bottom: phone ? 0 : openingTvBottomPx),
            child: CityMapView(
              snapshot: snapshot,
              daylight: daylight,
              dusk: !daylight,
              colorOf: colorOf,
              slotOf: slotOf,
              opening: marks,
              spotlight: spotlight ? openingLitCells(beat, [for (final player in plan.players) player.roadId]) : null,
              tokenGlide: gliding ? CityTokenGlide(from: glideFrom, progress: glideMs / cityTokenGlideMs) : null,
            ),
          ),
        ),
        if (beat == 1) _cards(marks) else _caption(context),
      ],
    );
  }

  /// Beat 2's cards: the TV's row along the bottom (up to four players; more are named on their map tags), or the
  /// phone host's one card for the player who landed last.
  Widget _cards(CityOpeningMarks marks) {
    final landed = [
      for (final player in plan.players)
        if (marks.landingOf(player.playerId) > 0) player,
    ];
    Widget card(OpeningPlayer player) => OpeningPlayerCard(
      key: ValueKey<String>('openingCard-${player.playerId}'),
      name: nameOf(player.playerId),
      district: player.district,
      color: colorOf?.call(player.playerId) ?? cityPlayerColour(player.seat),
    );
    if (phone) {
      if (landed.isEmpty) return const SizedBox.shrink();
      return Positioned(
        left: openingEdgePx,
        bottom: openingEdgePx,
        child: SizedBox(width: 280, child: card(landed.last)),
      );
    }
    if (plan.hasLanes) return const SizedBox.shrink();
    return Positioned(
      left: openingEdgePx,
      right: openingEdgePx,
      bottom: 12,
      height: openingTvBottomPx - 24,
      child: Row(
        children: [
          for (final player in plan.players) ...[
            Expanded(child: landed.contains(player) ? card(player) : const SizedBox.shrink()),
            if (player != plan.players.last) const SizedBox(width: ToySizes.space12),
          ],
        ],
      ),
    );
  }

  /// Beat 1's and beat 3's caption: a cream bar along the TV's bottom, or on the phone host plain text (beat 1) or a
  /// cream card (beat 3) bottom left.
  Widget _caption(BuildContext context) {
    final lines = beat == 0
        ? const [OpeningText.fourCorners]
        : [
            OpeningText.buildYourRoad,
            plan.solo ? OpeningText.reachPlaza(plan.games) : OpeningText.closestWins(plan.games),
          ];
    final look = ToyLookScope.of(context);
    final style = look.type.button.copyWith(color: look.colors.ink, height: 1.15);
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: phone ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        for (final line in lines) Text(line, style: style, textAlign: phone ? TextAlign.start : TextAlign.center),
      ],
    );
    if (!phone) {
      return Positioned(
        left: openingEdgePx,
        right: captionEndPx,
        bottom: 12,
        height: openingTvBottomPx - 24,
        child: OpeningPaper(
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: text),
          ),
        ),
      );
    }
    if (beat == 0) {
      final plain = look.type.body.copyWith(color: look.colors.paper, fontWeight: FontWeight.w800, height: 1.2);
      return Positioned(
        left: openingEdgePx,
        bottom: openingEdgePx,
        width: 280,
        child: Text(lines.single, style: plain),
      );
    }
    final body = look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800, height: 1.2);
    return Positioned(
      left: openingEdgePx,
      bottom: openingEdgePx,
      width: 300,
      child: OpeningPaper(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [for (final line in lines) Text(line, style: body)],
        ),
      ),
    );
  }
}
