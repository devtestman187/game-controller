import 'package:flutter/material.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;
import 'package:toy_look/toy_look.dart';

import '../../city/art/city_camera_solver.dart';
import '../../city/art/city_grid.dart' show CityCamera;
import '../../city/art/city_plan.dart';
import '../../city/art/city_scene.dart' show CitySnapshot;
import '../../city/stop_cards.dart' show stopBuildId;
import 'map_shop_text.dart';

/// The width of one tile on the screen, in logical pixels, zoomed on the player's own road and on the whole city, at the
/// wide size and the compact one (joined-mockups, section 2).
const _zoomTilePx = 80.0;
const _zoomTileCompactPx = 60.0;
const _wholeTilePx = 46.0;
const _wholeTileCompactPx = 36.0;

/// The button's top edge under the name pill and its height (a thumb-sized target), and the block the pill and the button
/// take on the map's top left, which the token keeps clear of.
const zoomButtonTopPx = 52.0;
const _zoomButtonHeightPx = 48.0;
const _buttonBlock = Size(280, 108);

/// The camera of the map screen: zoomed on this player's own road, or on [whole] the city. [railLeft] is the x of the
/// rail's left edge, so the map is placed in the part of the screen left of it.
CityCamera mapCamera({
  required CitySnapshot city,
  required String me,
  required Size size,
  required double railLeft,
  required bool whole,
  required bool compact,
}) {
  final visible = Rect.fromLTWH(0, 0, railLeft - ToySizes.space8, size.height);
  if (whole) {
    return cityWholeCamera(size: size, visible: visible, tileWidth: compact ? _wholeTileCompactPx : _wholeTilePx);
  }
  final own = city.tokens.where((token) => token.playerId == me).firstOrNull;
  if (own == null) {
    return cityWholeCamera(size: size, visible: visible, tileWidth: compact ? _wholeTileCompactPx : _wholeTilePx);
  }
  return cityRoadCamera(
    size: size,
    visible: visible,
    roadId: own.roadId,
    tokenIndex: own.tilePosition,
    tileWidth: compact ? _zoomTileCompactPx : _zoomTilePx,
    keepClear: [Offset.zero & _buttonBlock],
  );
}

/// The tiles the Build count picked would lay on this player's road, or null when Build is not picked (nothing, Save, a
/// card of another kind, or Open gate, which lays no tile).
CityPlan? mapPlan({
  required CitySnapshot city,
  required ChoiceShop? shop,
  required String? pickedId,
  required int count,
  required String me,
}) {
  if (shop == null || shop.nextTileGated || pickedId != stopBuildId) return null;
  final own = city.tokens.where((token) => token.playerId == me).firstOrNull;
  if (own == null) return null;
  return CityPlan(roadId: own.roadId, first: shop.tilesBuilt, count: count, label: MapShopText.upToHere);
}

/// The "Whole city" / "My road" button under the name pill: a paper pill 48 high.
class MapZoomButton extends StatelessWidget {
  const MapZoomButton({super.key, required this.isWhole, required this.onTap});

  /// Whether the whole city is shown, so the button offers the way back to the road.
  final bool isWhole;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return GestureDetector(
      key: const Key('mapZoomToggle'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _zoomButtonHeightPx),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: look.colors.paper,
            borderRadius: BorderRadius.circular(_zoomButtonHeightPx / 2),
            border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.view_agenda_outlined, size: 22, color: look.colors.ink),
                const SizedBox(width: ToySizes.space8),
                Text(
                  isWhole ? MapShopText.myRoad : MapShopText.wholeCity,
                  style: look.type.button.copyWith(fontSize: 17, color: look.colors.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
