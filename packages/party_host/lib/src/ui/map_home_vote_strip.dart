import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../night/night_vote.dart';
import '../text/variant_text.dart';
import 'map_home_header.dart';

// The strip's room in stage units (T1c): it fills the slot of the chip and the results banner, ending 20 units before the
// timer dial, and keeps this one size before, during and after the vote.
const _room = Rect.fromLTWH(1100, 52, 580, 122);

/// The vote strip of the map home (T1c): while the vote is open the call to vote, the seconds left, the offered games and
/// a bar that empties with the time; once it has settled, the game that won. Before any vote the strip is the same size
/// and draws nothing, so the chip and banner beside it never move.
///
/// Place it in a [Stack] over the stage; it takes no touches. Its key `mapHomeVoteStrip` is on the box that keeps the size.
class MapHomeVoteStrip extends ConsumerWidget {
  /// Creates the strip on [stage]; [pixelRatio] is device dp per frame px, for the text floor in logical px.
  const MapHomeVoteStrip({super.key, required this.stage, required this.pixelRatio});

  /// The stage the strip is placed on.
  final CityStage stage;

  /// Physical px per frame px.
  final double pixelRatio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vote = ref.watch(nightVoteProvider);
    final total = ref.watch(nightVoteDurationProvider).inSeconds;
    final unit = stage.unit;
    final fontPx = math.max(34 * unit, 12 / pixelRatio);
    final style = mapHomeStyle(fontPx);
    final result = vote?.result;
    final Widget words;
    if (vote == null) {
      words = const SizedBox.shrink();
    } else if (result != null) {
      words = Text(
        result.byChance ? VoteText.byChance(variantLabel(result.variant)) : VoteText.wins(variantLabel(result.variant)),
        key: const Key('mapHomeVoteResult'),
        style: style,
        maxLines: 1,
        softWrap: false,
      );
    } else {
      words = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, size: fontPx * 0.6, color: const Color(0xFF2E9E4F)),
              SizedBox(width: 10 * unit),
              Text(VoteText.voteNow, style: style, maxLines: 1, softWrap: false),
              SizedBox(width: 40 * unit),
              Text(
                VoteText.secondsLeft(vote.secondsLeft),
                key: const Key('mapHomeVoteSeconds'),
                style: style,
                maxLines: 1,
                softWrap: false,
              ),
            ],
          ),
          Text(
            vote.offered.map(variantLabel).join(' or '),
            key: const Key('mapHomeVoteGames'),
            style: style,
            maxLines: 1,
            softWrap: false,
          ),
        ],
      );
    }
    return Positioned.fromRect(
      rect: mapHomePlace(stage, _room),
      child: IgnorePointer(
        child: SizedBox(
          key: const Key('mapHomeVoteStrip'),
          child: vote == null
              ? null
              : DecoratedBox(
                  decoration: mapHomeSticker(stage, CityPalette.paper, 36),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24 * unit, 8 * unit, 24 * unit, 14 * unit),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: FittedBox(fit: BoxFit.scaleDown, child: words),
                          ),
                        ),
                        SizedBox(height: 6 * unit),
                        _Bar(
                          fraction: result != null || total <= 0 ? 0 : (vote.secondsLeft / total).clamp(0.0, 1.0),
                          unit: unit,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// The time bar under the words: a pale track and the green rest of the vote.
class _Bar extends StatelessWidget {
  const _Bar({required this.fraction, required this.unit});

  final double fraction;
  final double unit;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 8 * unit,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: CityPalette.ink.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4 * unit),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fraction,
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xFF2E9E4F), borderRadius: BorderRadius.circular(4 * unit)),
          ),
        ),
      ),
    ),
  );
}
