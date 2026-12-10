import 'package:flutter/material.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;
import 'package:toy_look/toy_look.dart';

import '../city/art/city_map_view.dart';
import '../city/art/city_scene.dart';
import '../city/stop_cards.dart' show stopBuildId, stopCards;
import '../city/stop_controller.dart' show stopDuration;
import '../night/opening_plan.dart';
import '../text/map_home_text.dart';
import '../text/opening_text.dart';
import 'map_shop/map_shop_body.dart' show mapShopRailPlace;
import 'map_shop/map_shop_cards.dart' show railTallTileHeightPx, railTileHeightPx;
import 'map_shop/map_shop_rail.dart';
import 'map_shop/map_shop_round.dart';
import 'opening_beats.dart';
import 'opening_bolts_card.dart' show OpeningBolt;
import 'opening_cards.dart';

/// Beat 4's body for [OpeningScreen.boltsBeat]: [OpeningBoltsMap].
Widget openingBoltsMap(
  BuildContext context,
  OpeningPlan plan, {
  required bool phone,
  required CitySnapshot snapshot,
  CityColorOf? colorOf,
}) => OpeningBoltsMap(plan: plan, phone: phone, snapshot: snapshot, colorOf: colorOf);

/// The gap between a callout and the rail, where its pointer stands, in frame px.
const _pointerGapPx = 16.0;

/// How far above its Bolts tile's centre the Bolts callout's bottom edge stands: it ends just under the tile, so the
/// Build callout can follow it right beside the Build tile.
const _boltsCalloutBelowPx = 36.0;

/// The space between the two callouts, in frame px.
const _calloutGapPx = 6.0;

/// Beat 4 (opening1a, "How Bolts work"): the city whole under the night scrim, with the real map-shop rail on the right
/// as the players' phones draw it: Bolts and Build lit, Time, dots, Less, Save and Lock in dimmed with the map. Cream
/// callouts left of the rail say how a game pays (beside Bolts) and what Bolts buy (beside Build); the "Game 1" banner
/// stands in the bottom strip, as cards 1 to 3 place their caption. Every word comes from [OpeningText] and every number
/// from the [plan]. The rail is a picture: it takes no tap, no focus and has no semantics, and its timer stands still.
///
/// The TV's rail is the one on the players' phones, so a small tag over it says where the shop is.
class OpeningBoltsMap extends StatelessWidget {
  const OpeningBoltsMap({super.key, required this.plan, required this.phone, required this.snapshot, this.colorOf});

  final OpeningPlan plan;

  /// Whether the host is a phone: smaller callouts under the title row, the rail above Next and Skip, no tag.
  final bool phone;

  /// The city to draw, and the color each player chose.
  final CitySnapshot snapshot;
  final CityColorOf? colorOf;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final name = plan.gameName;
    return KeyedSubtree(
      key: const Key('openingBoltsMap'),
      child: LayoutBuilder(
        builder: (context, box) {
          final place = mapShopRailPlace(box.maxWidth);
          // Under the title row and the TV's top buttons, and above the phone's bottom buttons.
          final bodyTop = look.sizes.buttonHeight + 2 * ToySizes.space16;
          final railLeft = box.maxWidth - place.edge - place.width;
          final calloutRight = railLeft - _pointerGapPx;
          final room = calloutRight - openingEdgePx;
          // The Bolts callout stands first; its bottom edge sets where the rail's Bolts tile is, and the Build callout
          // follows it beside the Build tile (the tiles are one gap apart).
          final boltsH = phone ? 112.0 : 250.0;
          final buildH = phone ? 64.0 : 90.0;
          final boltsW = (phone ? (plan.pay == OpeningPay.none ? 270.0 : 600.0) : 440.0).clamp(0.0, room);
          final buildW = (phone ? 270.0 : 340.0).clamp(0.0, room);
          final boltsTop = bodyTop;
          final boltsCentre = boltsTop + boltsH - _boltsCalloutBelowPx;
          final buildTop = boltsTop + boltsH + _calloutGapPx;
          final buildCentre = boltsCentre + railTileHeightPx / 2 + railGapPx + railTallTileHeightPx / 2;
          final railTop = boltsCentre - railTallTileHeightPx - railGapPx - railTileHeightPx / 2;
          final railBottom = phone ? bodyTop : openingTvBottomPx + place.bottom;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.only(bottom: phone ? 0 : openingTvBottomPx),
                  child: CityMapView(snapshot: snapshot, colorOf: colorOf, spotlight: const {}),
                ),
              ),
              Positioned(
                top: railTop,
                right: place.edge,
                width: place.width,
                bottom: railBottom,
                child: IgnorePointer(
                  child: ExcludeFocus(child: ExcludeSemantics(child: _rail())),
                ),
              ),
              if (!phone)
                Positioned(
                  top: railTop - _tagHeightPx - 4,
                  right: place.edge,
                  width: place.width,
                  height: _tagHeightPx,
                  child: const _ShopTag(),
                ),
              Positioned(
                left: calloutRight - boltsW,
                top: boltsTop,
                width: boltsW,
                height: boltsH,
                child: _Callout(
                  key: const Key('openingCalloutBolts'),
                  naturalWidth: phone ? (plan.pay == OpeningPay.none ? 250 : 576) : 420,
                  child: _BoltsContent(plan: plan, phone: phone),
                ),
              ),
              Positioned(
                left: calloutRight,
                top: boltsCentre - _pointerHeightPx / 2,
                width: _pointerGapPx,
                height: _pointerHeightPx,
                child: const _Pointer(),
              ),
              Positioned(
                left: calloutRight - buildW,
                top: buildTop,
                width: buildW,
                height: buildH,
                child: _Callout(
                  key: const Key('openingCalloutBuild'),
                  naturalWidth: phone ? 250 : 320,
                  child: _BuildContent(plan: plan),
                ),
              ),
              Positioned(
                left: calloutRight,
                top: (buildCentre - _pointerHeightPx / 2).clamp(buildTop, buildTop + buildH - _pointerHeightPx),
                width: _pointerGapPx,
                height: _pointerHeightPx,
                child: const _Pointer(),
              ),
              if (name != null) _banner(look, name),
            ],
          );
        },
      ),
    );
  }

  /// The real shop rail with the demo's numbers: the Bolts for one tile held, a Build of one picked, the round's full time
  /// standing still, and only Bolts and Build lit. The Build card is cut for a shop that allows more than one Build, so
  /// its title reads "Build 1" like the real shop's "Build N"; the Bolts tile still shows one tile's worth.
  Widget _rail() {
    final shop = ChoiceShop(bolts: plan.price, tilesBuilt: 0, roadLength: 4, tokenIndex: 0);
    final round = MapShopRound(
      cards: stopCards(bolts: plan.price * 3, tileCost: plan.price, buildCap: 3, tilesLeft: 3, nextTileGated: false),
      pickedId: stopBuildId,
      count: 1,
      locked: false,
      isPaused: false,
      leftMs: () => stopDuration.inMilliseconds,
    );
    return MapShopRail(
      round: round,
      shop: shop,
      actions: const MapShopActions(onPick: _noPick, onStep: _noStep, onLock: _noop, onUndo: _noop),
      isMenuOpen: false,
      onDots: _noop,
      fixedLeftMs: stopDuration.inMilliseconds,
      litTiles: const {'railBolts', 'railBuild'},
    );
  }

  /// The "Game 1" banner: the TV's bottom strip, or the phone host's corner.
  Widget _banner(ToyLook look, String name) {
    final text = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        OpeningText.gameOne(name),
        style: (phone ? look.type.button : look.type.title).copyWith(color: look.colors.ink),
        maxLines: 1,
      ),
    );
    final box = Container(
      key: const Key('openingBoltsBanner'),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12),
      decoration: BoxDecoration(
        color: look.colors.focus,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: text,
    );
    if (phone) return Positioned(left: openingEdgePx, bottom: openingEdgePx, width: 300, height: 44, child: box);
    return Positioned(
      left: openingEdgePx,
      right: openingEdgePx,
      bottom: 12,
      height: openingTvBottomPx - 24,
      child: box,
    );
  }
}

void _noop() {}
void _noPick(String id) {}
void _noStep(String id, int delta) {}

/// The tag's height over the TV's rail.
const _tagHeightPx = 52.0;

/// The height of a callout's pointer.
const _pointerHeightPx = 22.0;

/// "Shop: on your phone": over the TV's rail, which is the one on the players' phones.
class _ShopTag extends StatelessWidget {
  const _ShopTag();

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      key: const Key('openingShopTag'),
      decoration: BoxDecoration(
        color: look.colors.paper,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.all(ToySizes.space4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 92,
            child: Text(
              MapHomeText.shopOnPhone,
              textAlign: TextAlign.center,
              style: look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800, height: 1.1),
            ),
          ),
        ),
      ),
    );
  }
}

/// A cream callout of a fixed size: its content keeps its natural [naturalWidth] and scales down to fit the box.
class _Callout extends StatelessWidget {
  const _Callout({super.key, required this.naturalWidth, required this.child});

  final double naturalWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => OpeningPaper(
    padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space8),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(width: naturalWidth, child: child),
    ),
  );
}

/// A small right-pointing arrow in the gap between a callout and the rail.
class _Pointer extends StatelessWidget {
  const _Pointer();

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return CustomPaint(
      painter: _PointerPainter(fill: look.colors.focus, ink: look.colors.ink, width: look.sizes.outlineWidth),
    );
  }
}

class _PointerPainter extends CustomPainter {
  const _PointerPainter({required this.fill, required this.ink, required this.width});

  final Color fill;
  final Color ink;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.fill != fill || old.ink != ink || old.width != width;
}

/// Beside Build: what Bolts do, and the price.
class _BuildContent extends StatelessWidget {
  const _BuildContent({required this.plan});

  final OpeningPlan plan;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final head = look.type.button.copyWith(color: look.colors.ink, height: 1.15);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(OpeningText.boltsBuild, style: head),
        Text(OpeningText.boltsATile(plan.price), style: head),
      ],
    );
  }
}

/// Beside Bolts: what every game pays, the pay boxes of the plan's [OpeningPay], and the last game's multiplier. On the
/// phone host the pay boxes share a row with the words.
class _BoltsContent extends StatelessWidget {
  const _BoltsContent({required this.plan, required this.phone});

  final OpeningPlan plan;
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final head = look.type.button.copyWith(color: look.colors.ink, height: 1.15);
    final body = look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800, height: 1.2);
    final words = [
      Text(OpeningText.everyGamePays, style: head),
      if (!plan.solo) Text(OpeningText.winEarnMore, style: body),
    ];
    final pill = _LastGamePill(multiplier: plan.lastGameMultiplier);
    final pay = _pay(look);
    if (phone) {
      return Row(
        children: [
          SizedBox(
            width: 250,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...words,
                const SizedBox(height: ToySizes.space8),
                pill,
              ],
            ),
          ),
          if (pay != null) ...[const SizedBox(width: ToySizes.space12), SizedBox(width: 314, child: pay)],
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...words,
        const SizedBox(height: ToySizes.space8),
        if (pay != null) ...[pay, const SizedBox(height: ToySizes.space8)],
        pill,
      ],
    );
  }

  /// The pay boxes, or null when game 1 pays nothing to show.
  Widget? _pay(ToyLook look) {
    final label = ToyType.frameSmall.copyWith(color: look.colors.ink.withValues(alpha: 0.7), height: 1.2);
    switch (plan.pay) {
      case OpeningPay.team:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(OpeningText.shapeRacePays, style: label),
            const SizedBox(height: ToySizes.space4),
            Row(
              children: [
                Expanded(
                  child: _PayBox(
                    key: const Key('openingPayWinning'),
                    label: OpeningText.winningTeam,
                    amount: OpeningText.paysEach(plan.winnerBolts!),
                    fill: look.colors.focus,
                  ),
                ),
                const SizedBox(width: ToySizes.space12),
                Expanded(
                  child: _PayBox(
                    key: const Key('openingPayOther'),
                    label: OpeningText.otherTeam,
                    amount: OpeningText.paysEach(plan.loserBolts!),
                    fill: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        );
      case OpeningPay.solo:
        return _SoloBox(bolts: plan.soloBolts!);
      case OpeningPay.none:
        return null;
    }
  }
}

/// One team's box: its name over a bolt and its pay.
class _PayBox extends StatelessWidget {
  const _PayBox({super.key, required this.label, required this.amount, required this.fill});

  final String label;
  final String amount;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space8, vertical: ToySizes.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800, height: 1.1),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const OpeningBolt(size: 26),
                const SizedBox(width: ToySizes.space4),
                Text(amount, style: look.type.button.copyWith(color: look.colors.ink, height: 1.1)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The solo box: "Shape Race pays" and the bolts of first place, in one white box.
class _SoloBox extends StatelessWidget {
  const _SoloBox({required this.bolts});

  final int bolts;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      key: const Key('openingPaySolo'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space8),
        child: Row(
          children: [
            Expanded(
              child: Text(OpeningText.soloLine(bolts), style: look.type.button.copyWith(color: look.colors.ink)),
            ),
            const OpeningBolt(size: 26),
          ],
        ),
      ),
    );
  }
}

/// The red pill: "The last game pays x2".
class _LastGamePill extends StatelessWidget {
  const _LastGamePill({required this.multiplier});

  final int multiplier;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: look.colors.bad,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner * 2),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space4),
        child: Row(
          children: [
            const OpeningBolt(size: 24),
            Expanded(
              child: Text(
                OpeningText.lastGamePays(multiplier),
                textAlign: TextAlign.center,
                style: look.type.body.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 30),
          ],
        ),
      ),
    );
  }
}
