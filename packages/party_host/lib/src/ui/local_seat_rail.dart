import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/art/city_plan.dart';
import '../city/city_night.dart';
import '../city/city_snapshot.dart';
import '../city/stop_shop.dart';
import '../night/city_night_provider.dart';
import 'host_map_shop.dart' show HostPick;
import 'map_shop/map_shop_camera.dart' show mapPlan;
import 'map_shop/map_shop_rail.dart';
import 'map_shop/map_shop_round.dart';

/// The tiles [pick]'s Build would lay on [me]'s road, drawn on the stage's map with the "Up to here" chip (the old road strip
/// drew them for this seat; the joined phone's map shop draws them the same way), or null when no Build is picked, on the
/// gate pick round, or when nothing is planned.
CityPlan? localSeatPlan(CityNight night, HostPick pick, String me, {required bool isGatePick}) => isGatePick
    ? null
    : mapPlan(city: citySnapshot(night), shop: stopShop(night, me), pickedId: pick.id, count: pick.count, me: me);

/// The shared shop rail of a player who sits at a TV-look host screen (a TV's keyboard player, or the host phone showing the
/// TV look), drawn beside the map stage in place of the old local shop panel (map-home B9). Its picks go straight into the
/// stop's [round], through the same callbacks the host phone's own stop uses ([HostPick.actions]); the rail has no dots, since
/// no host menu stands behind them here. The pick is kept by the owner of [pick] (the stop panel), which also draws its planned
/// tiles on the map; [onChanged] tells it to redraw.
class LocalSeatRail extends ConsumerWidget {
  /// Creates the rail for the seat [me] in [round].
  const LocalSeatRail({
    super.key,
    required this.round,
    required this.me,
    required this.pick,
    required this.onChanged,
    required this.isGatePick,
    required this.leftMs,
    this.seatOf,
  });

  /// The seat a rival's face is drawn for on the gate pick's buttons, or null to keep their names.
  final int? Function(String playerId)? seatOf;

  /// The stop's open choice round.
  final ChoiceRound round;

  /// The id of the player at this screen.
  final String me;

  /// The seat's held pick, already synced to [round].
  final HostPick pick;

  /// Runs after the pick moved, so the map's plan and this rail are drawn again.
  final VoidCallback onChanged;

  /// Whether this is the gate pick round, which has no shop block (cards of rivals only).
  final bool isGatePick;

  /// The time left to choose now, in milliseconds.
  final int Function() leftMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final night = ref.watch(cityNightProvider);
    if (night == null) return const SizedBox.shrink();
    return MapShopRail(
      round: MapShopRound(
        cards: round.cardsFor(me),
        pickedId: pick.id,
        count: pick.count,
        locked: pick.locked,
        isPaused: round.isPaused,
        leftMs: leftMs,
      ),
      shop: isGatePick ? null : stopShop(night, me),
      actions: pick.actions(round, me, onChanged),
      isMenuOpen: false,
      onDots: null,
      saveBonus: night.rules.saveBonus,
      seatOf: seatOf,
    );
  }
}
