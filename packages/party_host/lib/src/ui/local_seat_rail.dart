import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/stop_shop.dart';
import '../night/city_night_provider.dart';
import 'host_map_shop.dart' show HostPick;
import 'map_shop/map_shop_rail.dart';
import 'map_shop/map_shop_round.dart';

/// The shared shop rail of a player who sits at a TV-look host screen (a TV's keyboard player, or the host phone showing
/// the TV look), drawn beside the map stage in place of the old local shop panel (map-home B9). Its picks go straight into
/// the stop's [round], through the same callbacks the host phone's own stop uses ([HostPick.actions]); the rail has no
/// dots, since no host menu stands behind them here. A new round (a new key) starts with no pick.
class LocalSeatRail extends ConsumerStatefulWidget {
  /// Creates the rail for the seat [me] in [round].
  const LocalSeatRail({
    super.key,
    required this.round,
    required this.me,
    required this.isGatePick,
    required this.leftMs,
  });

  /// The stop's open choice round.
  final ChoiceRound round;

  /// The id of the player at this screen.
  final String me;

  /// Whether this is the gate pick round, which has no shop block (cards of rivals only).
  final bool isGatePick;

  /// The time left to choose now, in milliseconds.
  final int Function() leftMs;

  @override
  ConsumerState<LocalSeatRail> createState() => _LocalSeatRailState();
}

class _LocalSeatRailState extends ConsumerState<LocalSeatRail> {
  final _pick = HostPick();

  @override
  Widget build(BuildContext context) {
    final night = ref.watch(cityNightProvider);
    if (night == null) return const SizedBox.shrink();
    final round = widget.round;
    _pick.sync(round);
    return MapShopRail(
      round: MapShopRound(
        cards: round.cardsFor(widget.me),
        pickedId: _pick.id,
        count: _pick.count,
        locked: _pick.locked,
        isPaused: round.isPaused,
        leftMs: widget.leftMs,
      ),
      shop: widget.isGatePick ? null : stopShop(night, widget.me),
      actions: _pick.actions(round, widget.me, () => setState(() {})),
      isMenuOpen: false,
      onDots: null,
    );
  }
}
