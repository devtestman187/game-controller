import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../text/map_home_text.dart';
import 'map_shop/map_shop_body.dart' show compactBelowPx, railWidthCompactPx, railWidthPx;
import 'map_shop/map_shop_cards.dart' show railSmallTextPx;
import 'night_widgets.dart';

/// One player's chip on the host phone's home: the rank, the name and the tiles to go.
typedef HostHomeChip = ({String id, int rank, String name, int tilesToGo});

/// Where the chips start from the left, clear of the name pill and the zoom button (the compact layout's pill is shorter),
/// and the room kept from the rail: the rail's edge, its width and a gap.
const _leftPx = 240.0;
const _leftCompactPx = 224.0;
const _topPx = 8.0;
const _gapPx = 8.0;

/// The widest a name is drawn on a chip, in logical pixels.
const _nameMaxPx = 96.0;

/// The standing at the top of the host phone's home between games (P3): the players two to a row, best first, each with its
/// rank (a crown for first), the name and "N to go"; on the final map the crown's reason under them. Taps go through to
/// the map. Place it in the map screen's stack.
class HostRankChips extends StatelessWidget {
  /// Creates the chips for [chips], best first; [reason] is the line under them, or null for none.
  const HostRankChips({super.key, required this.chips, required this.isFinal, this.reason});

  /// The players, best first.
  final List<HostHomeChip> chips;

  /// Whether these are the final scores (the crown is then the night's).
  final bool isFinal;

  /// The crown's reason on the final map, or the standing's own line between games; null draws none.
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < compactBelowPx;
        final right = (compact ? railWidthCompactPx + 16 : railWidthPx + 8) + _gapPx;
        return Padding(
          padding: EdgeInsets.only(left: compact ? _leftCompactPx : _leftPx, right: right, top: _topPx),
          child: Align(
            alignment: Alignment.topCenter,
            child: IgnorePointer(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topCenter,
                child: DecoratedBox(
                  key: const Key('hostHomeChips'),
                  decoration: BoxDecoration(
                    color: look.colors.paper,
                    borderRadius: BorderRadius.circular(ToySizes.cardCorner),
                    border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < chips.length; i += 2)
                          Padding(
                            padding: EdgeInsets.only(top: i == 0 ? 0 : ToySizes.space4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _Chip(chip: chips[i], isFinal: isFinal),
                                const SizedBox(width: ToySizes.space12),
                                if (i + 1 < chips.length) _Chip(chip: chips[i + 1], isFinal: isFinal),
                              ],
                            ),
                          ),
                        if (reason != null)
                          Padding(
                            padding: const EdgeInsets.only(top: ToySizes.space4),
                            child: Text(
                              reason!,
                              key: Key(isFinal ? 'mapHomeCrownLine' : 'mapHomeHeaderLine'),
                              maxLines: 1,
                              softWrap: false,
                              style: look.type.button.copyWith(fontSize: railSmallTextPx, color: look.colors.inkSoft),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.chip, required this.isFinal});

  final HostHomeChip chip;
  final bool isFinal;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final style = look.type.button.copyWith(fontSize: railSmallTextPx, color: look.colors.ink);
    return Row(
      key: Key('hostHomeChip-${chip.id}'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 26,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: look.colors.paper,
                  border: Border.all(color: look.colors.ink, width: 2),
                ),
                child: Center(child: Text('${chip.rank}', style: style)),
              ),
              if (chip.rank == 1)
                Positioned(
                  top: -9,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: NightCrown(
                      key: Key(isFinal ? 'nightCrown-${chip.id}' : 'mapHomeCrown-${chip.id}'),
                      size: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: ToySizes.space4),
        // A long name ends in an ellipsis, so the chip keeps its size and the tiles to go stay whole.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _nameMaxPx),
          child: Text(
            chip.name,
            key: Key('hostHomeName-${chip.id}'),
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: ToySizes.space8),
        Text(MapHomeText.toGo(chip.tilesToGo), style: style.copyWith(color: look.colors.inkSoft)),
      ],
    );
  }
}
