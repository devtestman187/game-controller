import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:protocol/protocol.dart' show ChoiceCard;

import '../city/city_snapshot.dart';
import '../city/stop_shop.dart';
import '../look_providers.dart';
import '../night/city_night_provider.dart';
import 'city_sentence.dart';
import 'device_pixels.dart';
import 'map_screen_provider.dart';
import 'map_shop/map_shop_body.dart';
import 'map_shop/map_shop_round.dart';
import 'stop_countdown_overlay.dart';

/// The widest the gate banner is drawn, in device pixels.
const _bannerMaxPx = 440.0;

/// The gap between the gate banner and the rail, in device pixels.
const _bannerGapPx = 8.0;

/// The dots' menu of the host phone's map screens: the phone app draws it (its settings, diagnostics and hosting live
/// there), so it hands the builder in here and party_host never imports the app. Null draws no menu.
final hostMapMenuProvider = Provider<MapShopMenuBuilder?>((ref) => null);

String? _noName(String id) => null;

/// The local player's held pick of one choice round: the card, how many, and whether it is locked in. The round does not
/// expose a held pick, so the screen keeps it; it belongs to the round it was made in.
final class HostPick {
  ChoiceRound? _round;

  /// The card held, or null.
  String? id;

  /// How many of [id] are held.
  int count = 1;

  /// Whether the choice is locked in.
  bool locked = false;

  /// Forgets a pick made in another round.
  void sync(ChoiceRound round) {
    if (identical(_round, round)) return;
    _round = round;
    id = null;
    count = 1;
    locked = false;
  }

  /// Stores the pick on [round] for [player] and keeps it; false (nothing stored) once the round is closed.
  bool store(ChoiceRound round, String player, {required String? pickId, required int count, required bool locked}) {
    if (round.isClosed) return false;
    round.pick(player, pickId: pickId, count: count, locked: locked);
    id = pickId;
    this.count = count;
    this.locked = locked;
    return true;
  }

  /// What a tap on the rail does for [player] in [round]: every change is stored through [store], then [changed] runs so
  /// the screen redraws. A locked or disabled card ignores taps; Build steps between 1 and its cap.
  MapShopActions actions(ChoiceRound round, String player, VoidCallback changed) {
    bool isEnabled(String cardId) => round.cardsFor(player).any((ChoiceCard c) => c.id == cardId && c.enabled);
    void put(String? pickId, int count, bool isLocked) {
      if (store(round, player, pickId: pickId, count: count, locked: isLocked)) changed();
    }

    return MapShopActions(
      onPick: (cardId) {
        if (locked || !isEnabled(cardId)) return;
        put(id == cardId ? null : cardId, 1, false);
      },
      onStep: (cardId, delta) {
        if (locked || !isEnabled(cardId)) return;
        final max = round.cardsFor(player).firstWhere((c) => c.id == cardId).maxCount;
        final next = ((id == cardId ? count : 0) + delta).clamp(1, max);
        if (id == cardId && next == count) return;
        put(cardId, next, false);
      },
      onLock: () {
        final held = id;
        if (held != null) put(held, count, true);
      },
      onUndo: () {
        if (locked) put(id, count, false);
      },
    );
  }
}

/// The host phone's own stop (map-home A4): the shared map-shop rail over the live city, in place of the old local shop
/// panel. The player's picks go straight into the stop's [round]; the pick is kept here, so a new round (a new key) starts
/// with none. The map screen takes the whole frame and is laid out in device pixels, so its targets stay thumb-sized.
class HostMapShop extends ConsumerStatefulWidget {
  const HostMapShop({
    super.key,
    required this.round,
    required this.me,
    required this.pillParts,
    required this.ownColor,
    this.ownSlot,
    required this.isGatePick,
    required this.leftMs,
    this.holdSeconds,
    this.banner,
    this.nameOf = _noName,
    this.seatOf,
  });

  /// The seat a rival's face is drawn for on the gate pick's buttons, or null to keep their names.
  final int? Function(String playerId)? seatOf;

  final ChoiceRound round;

  /// The id of the player at this screen.
  final String me;
  final List<SentencePart> pillParts;
  final Color? ownColor;

  /// The player's character colour slot (1 to 6) for the roads, or null when they have no character.
  final int? ownSlot;

  /// Whether this is the gate pick round, which has no shop block (cards of rivals only).
  final bool isGatePick;

  /// The time left to choose now, in milliseconds.
  final int Function() leftMs;

  /// The "Building in" number while the lock-in hold runs, else null.
  final int? holdSeconds;

  /// The gate banner (who picks a rival and why, or whose road the gate is on), drawn bottom right, left of the rail, over the map; null for none.
  final Widget? banner;

  /// A player's name, for the tap card.
  final String? Function(String id) nameOf;

  @override
  ConsumerState<HostMapShop> createState() => _HostMapShopState();
}

class _HostMapShopState extends ConsumerState<HostMapShop> {
  final _pick = HostPick();

  String get _me => widget.me;

  @override
  Widget build(BuildContext context) {
    final night = ref.watch(cityNightProvider);
    if (night == null) return const SizedBox.shrink();
    final round = widget.round;
    _pick.sync(round);
    final hold = widget.holdSeconds;
    final banner = widget.banner;
    return MapScreenMark(
      child: DevicePixels(
        child: Stack(
          key: const Key('stopMap'),
          children: [
            Positioned.fill(
              child: MapShopBody(
                // No strip of player Bolts chips along the bottom (owner, Dec 5): the rail holds the seat's Bolts and the tap
                // card each player's.
                snapshot: citySnapshot(night, showBolts: false),
                standingCity: citySnapshot(night),
                saveBonus: night.rules.saveBonus,
                me: _me,
                ownColor: widget.ownColor,
                ownSlot: widget.ownSlot,
                // The coming game (not yet applied, so its index is gamesPlayed) sets the board time.
                daylight: night.boardTimeFor(night.gamesPlayed, mapTime: ref.watch(lookSettingsProvider).mapTime),
                pillParts: widget.pillParts,
                round: MapShopRound(
                  cards: round.cardsFor(_me),
                  pickedId: _pick.id,
                  count: _pick.count,
                  locked: _pick.locked,
                  isPaused: round.isPaused,
                  leftMs: widget.leftMs,
                ),
                shop: widget.isGatePick ? null : stopShop(night, _me),
                actions: _pick.actions(round, _me, () => setState(() {})),
                menuBuilder: ref.watch(hostMapMenuProvider),
                nameOf: widget.nameOf,
                seatOf: widget.seatOf,
              ),
            ),
            if (banner != null)
              // Bottom, just left of the rail: clear of the name pill, the zoom button and the Plaza's name on the left.
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final place = mapShopRailPlace(box.maxWidth);
                    return Padding(
                      padding: EdgeInsets.only(right: place.edge + place.width + _bannerGapPx, bottom: place.bottom),
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: _bannerMaxPx),
                          child: banner,
                        ),
                      ),
                    );
                  },
                ),
              ),
            if (hold != null)
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, box) => ClipRect(
                    child: IgnorePointer(
                      child: StopCountdownOverlay(
                        key: const Key('stopCountdown'),
                        seconds: hold,
                        bodyPx: box.maxHeight,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
