import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_scene.dart';
import '../city/art/city_slot_map.dart' show CitySlotOf;
import '../city/art/city_token_glide.dart';
import '../night/opening_plan.dart';
import '../text/opening_text.dart';
import 'opening_beats.dart';
import 'opening_bolts_card.dart';

/// The room the TV's right column keeps for game 1 and the price, and the phone host's column beside its card.
const _tvColumnPx = 288.0;
const _phoneColumnPx = 280.0;

/// The short opening (opening1a, mockup 6), for a night after the long one ran to its end: one 8 s frame inside the
/// [OpeningScreen]'s frame, time bar and Skip. Everyone has landed already and the roads light up at once; the goal
/// is the caption and the game and the price sit beside it, so a returning table still sees who it is, where it goes,
/// what a tile costs and what comes first.
class OpeningShort extends StatelessWidget {
  const OpeningShort({
    super.key = const Key('openingShort'),
    required this.plan,
    required this.snapshot,
    required this.beatMs,
    required this.phone,
    required this.nameOf,
    this.colorOf,
    this.slotOf,
    this.glideFrom = const {},
    this.daylight = false,
  });

  /// Whether the map is a day board: the time of the coming game (game 0 at night start).
  final bool daylight;

  /// The tiles the tokens stood on before the opening ([OpeningMapBeat.glideFrom]); the frame's [beatMs] times the glide.
  final Map<String, CityTokenSpot> glideFrom;

  final OpeningPlan plan;
  final CitySnapshot snapshot;

  /// The milliseconds the frame has run: the roads light over its first 3 s.
  final int beatMs;

  /// Whether the host is a phone: the game and price stand beside the goal card, left of Skip.
  final bool phone;

  final String Function(String playerId) nameOf;
  final CityColorOf? colorOf;

  /// The colour slot (1 to 6) each player chose, for the roads; null when none is chosen.
  final CitySlotOf? slotOf;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final itemHeight = phone ? 44.0 : (openingTvBottomPx - 24 - ToySizes.space8) / 2;
    final name = plan.gameName;
    return Stack(
      children: [
        Positioned.fill(
          child: OpeningMapBeat(
            plan: plan,
            snapshot: snapshot,
            beat: 2,
            beatMs: beatMs,
            phone: phone,
            nameOf: nameOf,
            colorOf: colorOf,
            slotOf: slotOf,
            glideFrom: glideFrom,
            glideMs: beatMs,
            daylight: daylight,
            captionEndPx: openingEdgePx * 2 + _tvColumnPx,
          ),
        ),
        Positioned(
          left: phone ? openingEdgePx + 300 + ToySizes.space12 : null,
          right: phone ? null : openingEdgePx,
          bottom: phone ? openingEdgePx : 12,
          width: phone ? _phoneColumnPx : _tvColumnPx,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (name != null) ...[
                _Pill(
                  key: const Key('openingShortGame'),
                  height: itemHeight,
                  fill: look.colors.focus,
                  child: Text(OpeningText.gameOne(name), maxLines: 1, style: _style(look)),
                ),
                const SizedBox(height: ToySizes.space8),
              ],
              _Pill(
                key: const Key('openingShortPrice'),
                height: itemHeight,
                fill: look.colors.paper,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const OpeningBolt(size: 22),
                    const SizedBox(width: ToySizes.space4),
                    Text(OpeningText.boltsATile(plan.price), maxLines: 1, style: _style(look)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  TextStyle _style(ToyLook look) => look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800);
}

/// A rounded box in an ink outline, [height] tall, with [child] in the middle.
class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.height, required this.fill, required this.child});

  final double height;
  final Color fill;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Container(
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: child,
    );
  }
}
