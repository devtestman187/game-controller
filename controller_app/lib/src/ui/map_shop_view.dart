import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart'
    show CitySnapshot, MapShopActions, MapShopBody, MapShopRound, ToyLookScope, gateCardPrefix;
import 'package:protocol/protocol.dart' show ChoiceShop;

import '../providers.dart';
import 'choices_result.dart';
import 'map_shop_text.dart';
import 'party_menu.dart';
import 'phone_city.dart';

/// Where the rail puts its menu card: a gap under the rail's top row (8 + 56), and the dots' middle in from the rail's
/// right edge.
const _railMenuTopPx = 72.0;
const _railDotsMiddlePx = 25.5;

/// What the joined phone's map screen is drawn from: the round, the seat's shop block (null for the gate pick, which
/// has none) and the city.
typedef JoinedMap = ({ChoicesState choices, ChoiceShop? shop, CitySnapshot city});

/// The map screen's data, or null when the phone shows today's plain card list (opening1b): a round with a shop block
/// and a city ([mapShopProvider]), or the gate pick, whose cards all name a rival (`gate:` ids), with a city.
final joinedMapProvider = Provider<JoinedMap?>((ref) {
  final shop = ref.watch(mapShopProvider);
  if (shop != null) return (choices: shop.choices, shop: shop.shop, city: shop.city);
  final choices = ref.watch(choicesProvider);
  final city = ref.watch(cityProvider);
  if (choices == null || city == null) return null;
  final cards = choices.message.cards;
  if (cards.isEmpty || !cards.every((card) => card.id.startsWith(gateCardPrefix))) return null;
  return (choices: choices, shop: null, city: city);
});

/// The joined phone's map-first shop (opening1b): [MapShopBody] drawn from the phone's providers, its picks sent through
/// [choicesProvider] and the dots opening [PartyMenu].
class MapShopView extends ConsumerWidget {
  const MapShopView({super.key, required this.map});

  final JoinedMap map;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final state = map.choices;
    final end = state.end;
    final notifier = ref.read(choicesProvider.notifier);
    final client = ref.read(clientProvider);
    final players = ref.watch(clientStateProvider.select((s) => s.players));
    return MapShopBody(
      snapshot: phoneCitySnapshot(map.city),
      me: ref.watch(identityProvider).controllerId,
      ownColor: ownPlayerColor(ref, look),
      pillText: MapShopText.afterGame(
        ref.watch(identityProvider).name,
        state.message.round,
        ref.watch(nightGamesProvider),
      ),
      round: MapShopRound(
        cards: state.message.cards,
        pickedId: state.picked,
        count: state.count,
        locked: state.locked,
        isPaused: state.isPaused,
        leftMs: () => state.remainingMs(client.nowMs),
      ),
      shop: map.shop,
      actions: MapShopActions(
        onPick: notifier.pick,
        onStep: notifier.step,
        onLock: notifier.lock,
        onUndo: notifier.undo,
      ),
      result: end == null ? null : ChoicesResult(state: state, end: end),
      menuBuilder: (railRight, onClose) => PartyMenu(
        onClose: onClose,
        top: _railMenuTopPx,
        right: railRight,
        pointerRight: railRight + _railDotsMiddlePx,
      ),
      standingCity: map.city,
      nameOf: (id) => players.where((p) => p.id == id).firstOrNull?.name,
    );
  }
}
