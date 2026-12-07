import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:test_game/test_game.dart' show ArenaCoinIcon;

import '../layout_corner.dart';
import '../providers.dart';

/// The strip's height, in logical pixels: the mock-up's 48 px paper strip
/// across the top of a joined phone (M16 item 1, `proposal-mockups.html` frame
/// 0), [cornerTopPx] below the top like the corner's buttons.
const roundStripHeightPx = 48.0;

/// The strip's coin, a little smaller than the bar's own picture of the coin
/// (M16 item 1, mock-up frame 0).
const _roundCoinSize = 16.0;

/// The round's number and clock over a joined phone's pad (M16 item 1, mock-up
/// frame 0): on the look's paper strip, with the ink line under it, drawn only
/// while the view names a round or carries a clock. It holds no state and no
/// timer: every frame the host sends moves the clock. It fills the width it is
/// given, which [RoundStripSlot] sets (topbar1 pill slice).
class RoundStrip extends ConsumerWidget {
  const RoundStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final round = ref.watch(roundStateProvider);
    if (round == null || (round.round == null && round.timeLeftMs == null)) return const SizedBox.shrink();
    // This phone's own coins and place (M16 item 1): the last frame the game
    // drew names every player's coins, and this phone reads its own by the
    // player the host gave it. Nothing for a game that counts no coins, or a
    // phone that plays none.
    final drawn = ref.watch(viewDrawnProvider);
    final me = ref.watch(identityProvider).controllerId;
    final coins = drawn?.frame.coinsOf(me);
    final place = drawn?.frame.placeOf(me);
    final look = party.ToyLookScope.of(context);
    final style = look.type.button.copyWith(color: look.colors.ink);
    final label = round.round;
    final timeLeftMs = round.timeLeftMs;
    return Padding(
      padding: const EdgeInsets.only(top: cornerTopPx),
      child: Container(
        key: const Key('roundStrip'),
        height: roundStripHeightPx,
        color: look.colors.paper,
        foregroundDecoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: look.colors.ink, width: look.sizes.outlineWidth),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: party.ToySizes.space12),
        // The strip is a fixed 48 px, 568 wide at the least: the type grows with the system's text up to 1.3 times.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Row(
            children: [
              if (label != null) Text(_roundLabel(label, round.rounds), style: style),
              if (label != null && timeLeftMs != null) const SizedBox(width: party.ToySizes.space12),
              if (timeLeftMs != null) _ClockChip(timeLeftMs: timeLeftMs),
              if (coins != null) ...[
                const SizedBox(width: party.ToySizes.space12),
                const ArenaCoinIcon(size: _roundCoinSize),
                const SizedBox(width: party.ToySizes.space4),
                Text('$coins', key: const Key('roundCoins'), style: style),
              ],
              // The place takes what is left of the strip and ends it; a narrow strip cuts it, it never overflows.
              if (place != null)
                Expanded(
                  child: Text(
                    party.PhoneText.place(place),
                    key: const Key('roundPlace'),
                    style: style,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A round's label: "Round N of M", or "Round N" for a host that names no
/// series (M16 item 1, mock-up frame 0).
String _roundLabel(int round, int? rounds) => rounds == null ? 'Round $round' : 'Round $round of $rounds';

/// The strip's clock chip: the round's time left as `m:ss`, e.g. "0:42", from
/// the milliseconds each frame carries (M16 item 1, mock-up frame 0).
class _ClockChip extends StatelessWidget {
  const _ClockChip({required this.timeLeftMs});

  final int timeLeftMs;

  @override
  Widget build(BuildContext context) {
    final look = party.ToyLookScope.of(context);
    final style = look.type.button.copyWith(color: look.colors.ink, fontFeatures: const [FontFeature.tabularFigures()]);
    final minutes = timeLeftMs ~/ Duration.millisecondsPerMinute;
    final seconds = (timeLeftMs ~/ Duration.millisecondsPerSecond) % Duration.secondsPerMinute;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: party.ToySizes.space12, vertical: party.ToySizes.space4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(party.ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Text(party.PhoneText.clock(minutes, seconds), style: style),
    );
  }
}
