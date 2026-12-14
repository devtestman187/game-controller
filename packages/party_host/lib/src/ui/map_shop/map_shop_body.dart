import 'package:flutter/material.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;
import 'package:toy_look/toy_look.dart';

import '../../city/art/city_grid.dart' show CityCamera;
import '../../city/art/city_map_view.dart';
import '../../city/art/city_scene.dart' show CitySnapshot;
import '../city_sentence.dart';
import '../map_tap_card.dart';
import 'map_shop_camera.dart';
import 'map_shop_rail.dart';
import 'map_shop_round.dart';
import 'map_shop_text.dart';

/// How long the map home's camera takes to ease back to the map.
const mapEaseDuration = Duration(milliseconds: 600);

/// The rail's width at 852 and in the compact layout below [compactBelowPx], in logical pixels (joined-mockups).
const railWidthPx = 104.0;
const railWidthCompactPx = 116.0;

/// Below this window width the compact rule applies: the rail is 116 wide and keeps 16 from the right edge.
const compactBelowPx = 700.0;

/// The margins round the floating pieces, in logical pixels: top 8, right 8 (16 compact), bottom 8 (10 compact).
const _edgePx = 8.0;
const _edgeCompactPx = 16.0;
const _bottomCompactPx = 10.0;

/// The room the zoom button, the name pill and the waiting pill take, which the tap card stays off: the button's height,
/// and a width each for the button and the pill (the pill's text is the longest).
const _zoomButtonPx = 48.0;
const _zoomRoomPx = 180.0;
const _pillRoomPx = 280.0;

/// Where the floating rail stands in a window [windowWidth] wide: its distance from the right edge ([edge]) and from the
/// bottom ([bottom]), and its [width]. The top is always 8 from the edge of the window.
({double edge, double bottom, double width, double top}) mapShopRailPlace(double windowWidth) {
  final compact = windowWidth < compactBelowPx;
  return (
    edge: compact ? _edgeCompactPx : _edgePx,
    bottom: compact ? _bottomCompactPx : _edgePx,
    width: compact ? railWidthCompactPx : railWidthPx,
    top: _edgePx,
  );
}

String? _noName(String playerId) => null;

/// The dots' menu, drawn over the whole screen: [railRight] is the rail's distance from the right edge, [onClose] closes it.
typedef MapShopMenuBuilder = Widget Function(double railRight, VoidCallback onClose);

/// The map-first shop (opening1b, joined-mockups A1d to A6d) drawn from plain data: the live city over the whole
/// screen, the floating rail on the right, the name pill top left. No top bar and no strip. Once the round ends, the
/// [result] shows over the map in place of the rail. [snapshot] is the city as this screen draws it, [me] is this player's
/// id and [ownColor] their color on the map; [menuBuilder] draws the dots' menu (null: the dots open nothing).
class MapShopBody extends StatefulWidget {
  const MapShopBody({
    super.key,
    required this.snapshot,
    required this.me,
    required this.ownColor,
    this.ownSlot,
    this.pillText,
    this.pillParts,
    required this.round,
    required this.shop,
    required this.actions,
    this.result,
    this.menuBuilder,
    this.nameOf = _noName,
    this.standingCity,
    this.railBuilder,
    this.extras = const [],
    this.easeIn = false,
    this.saveBonus = 2,
    this.seatOf,
    this.daylight = false,
  }) : assert(pillText != null || pillParts != null, 'The name pill needs its text or its parts.');

  /// Whether the map is a day board: the time of the coming game, which the caller reads from the night's board time.
  final bool daylight;

  /// The seat a rival's face is drawn for on the gate pick's buttons, or null to keep their names.
  final int? Function(String playerId)? seatOf;

  /// The night's save bonus, for the shop rail's Save coin.
  final int saveBonus;

  /// Whether the camera eases in from the whole-city shot over [mapEaseDuration] when this body first builds (the host
  /// phone's map home coming back); a cut under reduced motion. False draws the computed camera at once.
  final bool easeIn;

  /// Pieces drawn over the map and the pills but under the menu (the host phone's rank chips): [Positioned] children of the
  /// screen's stack.
  final List<Widget> extras;

  /// Draws the rail in the shop's place (the host phone's home between games), given whether the menu is open and the dots'
  /// tap; null draws the shop's own rail.
  final Widget Function(bool isMenuOpen, VoidCallback onDots)? railBuilder;

  final CitySnapshot snapshot;
  final String me;
  final Color? ownColor;

  /// The player's character colour slot (1 to 6) for the roads, or null when they have no character.
  final int? ownSlot;

  /// The name pill's text, or null when [pillParts] gives it.
  final String? pillText;

  /// The name pill's sentence as parts, a player's name as their face; used in place of [pillText].
  final List<SentencePart>? pillParts;
  final MapShopRound round;

  /// The seat's shop block, or null on the gate pick.
  final ChoiceShop? shop;
  final MapShopActions actions;

  /// What the round gave the player, once it ended; shown in place of the rail.
  final Widget? result;
  final MapShopMenuBuilder? menuBuilder;

  /// A player's name for the tap card, or null when this screen has none.
  final String? Function(String playerId) nameOf;

  /// The city with every seat's Bolts, for the tap card's standing, when [snapshot] is drawn without the Bolts strip.
  final CitySnapshot? standingCity;

  @override
  State<MapShopBody> createState() => _MapShopBodyState();
}

class _MapShopBodyState extends State<MapShopBody> with SingleTickerProviderStateMixin {
  bool _menuOpen = false;

  /// Whether the map shows the whole city; false is zoomed on this player's own road.
  bool _isWhole = false;

  /// The ease of the first camera: 0 is the whole-city shot, 1 the computed camera.
  late final AnimationController _ease = AnimationController(
    vsync: this,
    duration: mapEaseDuration,
    value: widget.easeIn ? 0 : 1,
  );
  bool _easeStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_easeStarted) return;
    _easeStarted = true;
    if (!widget.easeIn) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _ease.value = 1;
    } else {
      _ease.forward();
    }
  }

  @override
  void dispose() {
    _ease.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final me = widget.me;
    final result = widget.result;
    final menu = widget.menuBuilder;
    return Material(
      key: const Key('mapShop'),
      color: look.colors.background,
      child: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxWidth < compactBelowPx;
          final place = mapShopRailPlace(box.maxWidth);
          final edge = place.edge;
          final bottom = place.bottom;
          final railWidth = place.width;
          final camera = mapCamera(
            city: widget.snapshot,
            me: me,
            size: box.biggest,
            railLeft: box.maxWidth - edge - railWidth,
            whole: _isWhole,
            compact: compact,
          );
          return Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _ease,
                  builder: (context, _) => CityMapView(
                    snapshot: widget.snapshot,
                    daylight: widget.daylight,
                    dusk: !widget.daylight,
                    colorOf: (id) => id == me ? widget.ownColor : null,
                    slotOf: (id) => id == me ? widget.ownSlot : null,
                    camera: _ease.isCompleted
                        ? camera
                        : CityCamera.lerp(
                            mapCamera(
                              city: widget.snapshot,
                              me: me,
                              size: box.biggest,
                              railLeft: box.maxWidth - edge - railWidth,
                              whole: true,
                              compact: compact,
                            ),
                            camera,
                            Curves.easeOutCubic.transform(_ease.value),
                          ),
                    plan: result == null
                        ? mapPlan(
                            city: widget.snapshot,
                            shop: widget.shop,
                            pickedId: widget.round.pickedId,
                            count: widget.round.count,
                            me: me,
                          )
                        : null,
                  ),
                ),
              ),
              if (!_isWhole)
                Positioned.fill(
                  child: MapTapLayer(
                    snapshot: widget.standingCity ?? widget.snapshot,
                    camera: camera,
                    me: me,
                    nameOf: widget.nameOf,
                    colorOf: (id) => id == me ? widget.ownColor : null,
                    keepClear: [
                      // The rail, the name pill, the zoom button and the waiting pill: the card never covers them.
                      Rect.fromLTRB(box.maxWidth - edge - railWidth - 4, 0, box.maxWidth, box.maxHeight),
                      Rect.fromLTWH(edge, _edgePx, _pillRoomPx, zoomButtonTopPx - _edgePx),
                      Rect.fromLTWH(edge, zoomButtonTopPx, _zoomRoomPx, _zoomButtonPx),
                      if (widget.round.locked)
                        Rect.fromLTWH(
                          box.maxWidth - edge - railWidth - 2 * _edgePx - _zoomRoomPx,
                          box.maxHeight - bottom - _zoomButtonPx,
                          _zoomRoomPx,
                          _zoomButtonPx,
                        ),
                    ],
                  ),
                ),
              Positioned(
                top: _edgePx,
                left: edge,
                right: edge + railWidth + _edgePx,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: NamePill(parts: widget.pillParts ?? [SentencePart.words(widget.pillText!)]),
                ),
              ),
              Positioned(
                top: zoomButtonTopPx,
                left: edge,
                child: MapZoomButton(isWhole: _isWhole, onTap: () => setState(() => _isWhole = !_isWhole)),
              ),
              if (result == null)
                Positioned(
                  top: _edgePx,
                  right: edge,
                  bottom: bottom,
                  width: railWidth,
                  child: () {
                    void toggle() => setState(() => _menuOpen = !_menuOpen);
                    return widget.railBuilder?.call(_menuOpen, toggle) ??
                        MapShopRail(
                          round: widget.round,
                          shop: widget.shop,
                          actions: widget.actions,
                          isMenuOpen: _menuOpen,
                          onDots: toggle,
                          saveBonus: widget.saveBonus,
                          seatOf: widget.seatOf,
                        );
                  }(),
                )
              else
                Positioned(
                  left: edge,
                  right: edge,
                  bottom: bottom + ToySizes.space8,
                  child: Center(
                    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: result),
                  ),
                ),
              if (result == null && widget.round.locked)
                Positioned(right: edge + railWidth + _edgePx, bottom: bottom, child: const WaitingPill()),
              ...widget.extras,
              if (_menuOpen && menu != null)
                Positioned.fill(child: menu(edge, () => setState(() => _menuOpen = false))),
            ],
          );
        },
      ),
    );
  }
}

/// The top-left pill: the player's name and the game the stop follows, on the look's yellow.
class NamePill extends StatelessWidget {
  const NamePill({super.key, required this.parts});

  /// The pill's sentence: a player's name as their face, the words as text.
  final List<SentencePart> parts;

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
        child: CitySentence(
          parts: parts,
          style: look.type.button.copyWith(fontSize: 17, color: look.colors.ink),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// "Waiting for the others", on the map beside Undo once this player has locked in (the rail is too narrow for it).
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
        child: Text(MapShopText.waiting, style: look.type.button.copyWith(fontSize: 17, color: look.colors.ink)),
      ),
    );
  }
}
