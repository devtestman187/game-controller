import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../text/night_text.dart';
import 'city_face.dart';

/// The full-screen beat before a City Rush night's last game (MUSTHAVES item 3): "Last round: double points!", a red
/// "x2" chip and the game line, over the whole frame while the last how-to card waits. It absorbs taps, so no button
/// of the scoreboard under it works while the director picks.
class LastRoundBeat extends StatelessWidget {
  /// The beat of the night's last round, number [rounds] of [rounds].
  const LastRoundBeat({required this.rounds, this.cityRush = false, super.key = const Key('lastRoundBeat')});

  /// How many games the night has; the beat is for the last one.
  final int rounds;

  /// Whether this beat is City Rush's (its words say "game" and "double Bolts"); a party night keeps "round".
  final bool cityRush;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final colors = look.colors;
    return AbsorbPointer(
      child: ColoredBox(
        color: colors.background,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(ToySizes.space16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    cityRush ? NightText.lastGameBanner : NightText.lastRoundBanner,
                    style: look.type.title.copyWith(color: colors.onBackground),
                  ),
                  const SizedBox(height: ToySizes.space16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // City Rush's bonus is Bolts, so the bolt sits beside the "x2" chip (lesstext M4).
                      if (cityRush) ...[
                        CityStatusIcon(kind: CityStatusIconKind.bolt, size: look.type.clock.fontSize),
                        const SizedBox(width: ToySizes.space8),
                      ],
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.bad,
                          border: Border.all(color: colors.ink, width: look.sizes.outlineWidth),
                          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: ToySizes.space16, vertical: ToySizes.space8),
                          child: Text(NightText.lastRoundChip, style: look.type.clock.copyWith(color: colors.paper)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ToySizes.space16),
                  Text(
                    cityRush ? NightText.gameOf(rounds, rounds) : NightText.roundOf(rounds, rounds),
                    style: look.type.button.copyWith(color: colors.onBackground),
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
