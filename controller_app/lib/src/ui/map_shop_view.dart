import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart'
    show CityMapView, CitySnapshot, ToyLookScope, ToySizes, gateCardPrefix;
import 'package:protocol/protocol.dart' show ChoiceShop;

import '../providers.dart';
import 'choices_result.dart';
import 'joined_menu.dart';
import 'map_shop_camera.dart';
import 'map_shop_rail.dart';
import 'map_shop_text.dart';
import 'phone_city.dart';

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

/// The rail's width at 852 and in the compact layout below [compactBelowPx], in logical pixels (joined-mockups).
const railWidthPx = 104.0;
const railWidthCompactPx = 116.0;

/// Below this window width the compact rule applies: the rail is 116 wide and keeps 16 from the right edge.
const compactBelowPx = 700.0;

/// The margins round the floating pieces, in logical pixels: top 8, right 8 (16 compact), bottom 8 (10 compact).
const _edgePx = 8.0;
const _edgeCompactPx = 16.0;
const _bottomCompactPx = 10.0;

/// The joined phone's map-first shop (opening1b, joined-mockups A1d to A6d): the live city over the whole screen, the
/// floating rail on the right, the name pill top left. No top bar and no strip. Once the round ends, the result shows
/// over the map in place of the rail.
class MapShopView extends ConsumerStatefulWidget {
  const MapShopView({super.key, required this.map});

  final JoinedMap map;

  @override
  ConsumerState<MapShopView> createState() => _MapShopViewState();
}

class _MapShopViewState extends ConsumerState<MapShopView> {
  bool _menuOpen = false;

  /// Whether the map shows the whole city; false is zoomed on this player's own road.
  bool _isWhole = false;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final map = widget.map;
    final state = map.choices;
    final end = state.end;
    final name = ref.watch(identityProvider).name;
    final games = ref.watch(nightGamesProvider);
    final ownColor = ownPlayerColor(ref, look);
    final me = ref.watch(identityProvider).controllerId;
    return Material(
      key: const Key('mapShop'),
      color: look.colors.background,
      child: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxWidth < compactBelowPx;
          final edge = compact ? _edgeCompactPx : _edgePx;
          final bottom = compact ? _bottomCompactPx : _edgePx;
          final railWidth = compact ? railWidthCompactPx : railWidthPx;
          final camera = mapCamera(
            map: map,
            me: me,
            size: box.biggest,
            railLeft: box.maxWidth - edge - railWidth,
            whole: _isWhole,
            compact: compact,
          );
          return Stack(
            children: [
              Positioned.fill(
                child: CityMapView(
                  snapshot: phoneCitySnapshot(map.city),
                  colorOf: (id) => id == me ? ownColor : null,
                  camera: camera,
                  plan: end == null ? mapPlan(map: map, me: me) : null,
                ),
              ),
              Positioned(
                top: _edgePx,
                left: edge,
                right: edge + railWidth + _edgePx,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: NamePill(text: MapShopText.afterGame(name, state.message.round, games)),
                ),
              ),
              Positioned(
                top: zoomButtonTopPx,
                left: edge,
                child: MapZoomButton(isWhole: _isWhole, onTap: () => setState(() => _isWhole = !_isWhole)),
              ),
              if (end == null)
                Positioned(
                  top: _edgePx,
                  right: edge,
                  bottom: bottom,
                  width: railWidth,
                  child: MapShopRail(
                    state: state,
                    shop: map.shop,
                    isMenuOpen: _menuOpen,
                    onDots: () => setState(() => _menuOpen = !_menuOpen),
                  ),
                )
              else
                Positioned(
                  left: edge,
                  right: edge,
                  bottom: bottom + ToySizes.space8,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: ChoicesResult(state: state, end: end),
                    ),
                  ),
                ),
              if (end == null && state.locked)
                Positioned(
                  right: edge + railWidth + _edgePx,
                  bottom: bottom,
                  child: const WaitingPill(),
                ),
              if (_menuOpen)
                Positioned.fill(
                  child: JoinedMenu(
                    railRight: edge,
                    onClose: () => setState(() => _menuOpen = false),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

}


/// The top-left pill: the player's name and the game the stop follows, on the look's yellow.
class NamePill extends StatelessWidget {
  const NamePill({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      key: const Key('namePill'),
      decoration: BoxDecoration(
        color: look.colors.star,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner * 2),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space4),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: look.type.button.copyWith(fontSize: 17, color: look.colors.ink),
        ),
      ),
    );
  }
}

/// "Waiting for the others", on the map beside Undo once this phone has locked in (the rail is too narrow for it).
class WaitingPill extends StatelessWidget {
  const WaitingPill({super.key});

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      key: const Key('waitingPill'),
      decoration: BoxDecoration(
        color: look.colors.paper,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner * 2),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space8),
        child: Text(
          MapShopText.waiting,
          style: look.type.button.copyWith(fontSize: 17, color: look.colors.ink),
        ),
      ),
    );
  }
}

