import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_standing.dart';
import '../city/city_snapshot.dart';
import '../look_providers.dart';
import '../night/city_night_provider.dart';
import '../night/night_final.dart';
import '../night/party_night.dart';
import '../providers.dart';
import '../text/map_home_text.dart';
import '../text/night_text.dart';
import 'city_sentence.dart';
import 'city_stop_banner.dart' show cityTokenSeats, faceSeatOf, stopPickerColor, stopPickerSlot;
import 'device_pixels.dart';
import 'host_home_chips.dart';
import 'host_home_rail.dart';
import 'host_map_shop.dart' show hostMapMenuProvider;
import 'host_seat.dart';
import 'map_screen_provider.dart';
import 'map_shop/map_shop_body.dart';
import 'map_shop/map_shop_round.dart';
import 'night_widgets.dart' show NightConfetti;
import 'phone_extra_lines.dart';

/// Nothing is chosen between games: an idle round, so the shared body draws no plan and no waiting pill.
final _idle = MapShopRound(cards: const [], pickedId: null, count: 1, locked: false, isPaused: false, leftMs: () => 0);

void _nothing() {}

void _nothingToDo(String cardId) {}

void _nothingToStep(String cardId, int delta) {}

const _noActions = MapShopActions(onPick: _nothingToDo, onStep: _nothingToStep, onLock: _nothing, onUndo: _nothing);

/// The host phone's home between games and at the final scores (map-home B8, pictures P3 and P3b): the shared map screen
/// with no shop. The map is zoomed on the phone's own road (or the whole city when it has no player), with the name pill,
/// the zoom button, the tap cards and the dots' menu of the stop; the standing is the rank chips at the top; the rail holds
/// the dots, the Bolts and [wayOn]. It marks itself as a map screen, so the phone's top bar goes.
///
/// [wayOn] is what the way on is for this night (the next game and Start, the host's two game buttons, or Back to games on
/// the final map), already waiting for the how-to card; null leaves the rail's bottom empty.
class HostMapHome extends ConsumerWidget {
  /// Creates the home.
  const HostMapHome({super.key, required this.wayOn});

  /// The way on at the rail's bottom, or null for none.
  final Widget? wayOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final night = ref.watch(cityNightProvider);
    final party = ref.watch(partyNightProvider);
    if (night == null || party == null) return const SizedBox.shrink();
    final roster = ref.watch(gamePlayersProvider);
    final byId = {for (final p in roster) p.id: p};
    final me = roster.where(isOnHostScreen).firstOrNull;
    final isFinal = ref.watch(nightFinalProvider);
    final outcome = isFinal ? finalOutcome(party, night, roster) : null;
    String nameOf(String id) => NightText.playerName(byId[id]?.nickname, byId[id]?.number ?? 0);
    final games = night.rules.nightGames;
    final after = isFinal ? NightText.finalScores : MapHomeText.afterGame(party.round, games);
    final snapshot = citySnapshot(night);
    // Every face is drawn for the seat of the player's token on the map, as the tap card draws it.
    final tokenSeats = cityTokenSeats(snapshot);
    // The pill's name is the player's face, drawn for their seat as the chips draw it.
    final pill = me == null
        ? [SentencePart.words(after)]
        : sentenceParts([SentenceName(nameOf(me.id), faceSeatOf(me, tokenSeats))], (n) => '${n[0]} · $after');
    final chips = [
      for (final s in cityStandings(snapshot))
        (
          id: s.playerId,
          rank: s.rank,
          name: nameOf(s.playerId),
          tilesToGo: s.tilesToGo,
          seat: faceSeatOf(byId[s.playerId], tokenSeats),
          bolts: s.bolts,
          // The host home is between games: no stop is open, so there is no lock to show.
          isLocked: null,
        ),
    ];
    return MapScreenMark(
      child: DevicePixels(
        child: KeyedSubtree(
          key: const Key('mapHomeMap'),
          child: MapShopBody(
            // The standing is the chips (and the tap card): no strip of Bolts along the bottom.
            snapshot: citySnapshot(night, showBolts: false),
            standingCity: snapshot,
            me: me?.id ?? '',
            ownColor: me == null ? null : stopPickerColor(me, ToyLookScope.of(context).colors),
            ownSlot: me == null ? null : stopPickerSlot(me),
            // The coming game (not yet applied, so its index is gamesPlayed) sets the board time.
            daylight: night.boardTimeFor(night.gamesPlayed, mapTime: ref.watch(lookSettingsProvider).mapTime),
            pillParts: pill,
            round: _idle,
            easeIn: true,
            shop: null,
            actions: _noActions,
            menuBuilder: ref.watch(hostMapMenuProvider),
            nameOf: nameOf,
            railBuilder: (isMenuOpen, onDots) => HostHomeRail(
              bolts: me == null ? null : night.bolts(me.id),
              isMenuOpen: isMenuOpen,
              onDots: onDots,
              wayOn: wayOn,
            ),
            extras: [
              // The celebration over the final map, as on the TV; it takes no touches.
              if (isFinal)
                const Positioned.fill(
                  child: IgnorePointer(child: NightConfetti(key: Key('nightConfetti'))),
                ),
              Positioned.fill(
                // A full night on a narrow phone drops the reason line (owner, Dec 10); the Builder reads the width
                // from inside DevicePixels.
                child: Builder(
                  builder: (context) => HostRankChips(
                    chips: chips,
                    isFinal: isFinal,
                    reason: isFinal && !hidesExtraLines(context, chips.length)
                        ? outcome?.reason ?? MapHomeText.closestLeads
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
