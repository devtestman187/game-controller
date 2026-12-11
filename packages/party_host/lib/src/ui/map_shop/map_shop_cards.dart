import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:protocol/protocol.dart' show ChoiceCard, ChoiceShop;
import 'package:toy_look/toy_look.dart';

import '../../city/gate_round.dart' show gateTargetOfCard;
import '../../city/stop_cards.dart' show stopBuildId, stopRoadworksId, stopSaveId;
import '../city_face.dart';
import 'map_shop_round.dart';
import 'map_shop_text.dart';

/// A card's text as the player reads it: "Build 2" for a counted card holding 2, else its title.
String choiceCardLabel(ChoiceCard card, int count) => card.maxCount > 1 ? '${card.title} $count' : card.title;

/// The rail's tile heights, in logical pixels (joined-mockups): every tile is a thumb-sized target of at least 48.
const railTileHeightPx = 48.0;
const railTallTileHeightPx = 56.0;

/// The text sizes of the rail: 17 for the Bolts row, 14.5 for the small lines (no text under 14.4 in the mock-ups).
const railBigTextPx = 17.0;
const railSmallTextPx = 15.2;

/// The rival's face on a gate-pick button is at least this big (three quarters of the tile), so it fills the button.
const _pickFaceMinPx = 42.0;

/// How strong the picked tile's green tint is over the paper.
const _pickedTintAlpha = 0.35;

/// How much of the page's wall color tints an inert tile's paper, and how much of the ink its text and edge keep: the
/// result is an opaque, muted lavender (colors, never Opacity, so the map cannot show through).
const _inertTintAlpha = 0.45;
const _inertInkAlpha = 0.5;

/// The colors of a tile that takes no tap (locked in, or too poor): all opaque.
class _Inert {
  _Inert(ToyLook look)
    : fill = Color.alphaBlend(look.colors.wall.withValues(alpha: _inertTintAlpha), look.colors.paper),
      ink = Color.alphaBlend(look.colors.ink.withValues(alpha: _inertInkAlpha), look.colors.paper);

  final Color fill;
  final Color ink;
}

/// One rounded paper tile of the rail: at least [height] high, a tap target when [onTap] is given. An [isInert] tile is
/// a muted, opaque lavender.
class RailTile extends StatelessWidget {
  const RailTile({
    super.key,
    required this.child,
    required this.height,
    this.onTap,
    this.fill,
    this.ring,
    this.isInert = false,
  });

  final Widget child;
  final double height;
  final VoidCallback? onTap;
  final Color? fill;

  /// The picked tile's gold ring, or null.
  final Color? ring;

  /// Whether the tile is inert (locked in or unaffordable): muted and opaque.
  final bool isInert;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final inert = _Inert(look);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap ?? () {},
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isInert ? inert.fill : fill ?? look.colors.paper,
            border: Border.all(
              color: isInert ? inert.ink : ring ?? look.colors.ink,
              width: look.sizes.outlineWidth * (ring == null ? 1 : 2),
            ),
            borderRadius: BorderRadius.circular(ToySizes.cardCorner),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A line of the rail's text in the look's ink, or in [color] when given.
class RailText extends StatelessWidget {
  const RailText(this.text, {super.key, required this.size, this.isSoft = false, this.color, this.maxLines = 1});

  final String text;

  /// The rows the text wraps to before it ends in an ellipsis; a tile taller than its minimum grows to fit them.
  final int maxLines;
  final double size;
  final bool isSoft;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Text(
      text,
      maxLines: maxLines,
      // Only a wrapped (two-row) text centers; a one-line row keeps the alignment it had before 48795ab1.
      textAlign: maxLines > 1 ? TextAlign.center : null,
      overflow: TextOverflow.ellipsis,
      style: look.type.button.copyWith(
        fontSize: size,
        color: color ?? (isSoft ? look.colors.inkSoft : look.colors.ink),
      ),
    );
  }
}

/// One card of the round as a tile: Build with its count and cost (Open gate when gated, greyed with what it needs
/// when the Bolts fall short), Save with its coin, Roadworks, or a plain tile for any other card (the gate pick's
/// rivals). A tap on a counted card adds one; on any other card it picks or clears it. A card that is locked in or
/// unaffordable is an opaque, muted tile.
class CardTile extends StatelessWidget {
  const CardTile({
    super.key,
    required this.card,
    required this.round,
    required this.shop,
    required this.inert,
    required this.actions,
    required this.saveBonus,
    this.seatOf,
  });

  /// The seat a rival's face is drawn for on the gate pick's buttons, or null to keep the name.
  final int? Function(String playerId)? seatOf;

  /// The Bolts the Save coin shows: the running night's own bonus.
  final int saveBonus;
  final ChoiceCard card;
  final MapShopRound round;
  final MapShopActions actions;
  final ChoiceShop? shop;
  final bool inert;

  Key get _key => switch (card.id) {
    stopBuildId => const Key('railBuild'),
    stopSaveId => const Key('railSave'),
    stopRoadworksId => const Key('railRoadworks'),
    _ => Key('railCard-${card.id}'),
  };

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final isPicked = round.pickedId == card.id;
    final isMuted = !card.enabled || inert;
    final canTap = !isMuted;
    // Save keeps the paper under its gold ring when picked (A5d); the other cards take the green tint (A1d).
    final tint = isPicked && card.id != stopSaveId;
    return SizedBox(
      key: _key,
      child: Builder(
        builder: (context) {
          final (body, height) = _body(context, look, isMuted ? _Inert(look).ink : null);
          return RailTile(
            height: height,
            fill: tint
                ? Color.alphaBlend(look.colors.good.withValues(alpha: _pickedTintAlpha), look.colors.paper)
                : null,
            ring: isPicked && !isMuted ? look.colors.star : null,
            isInert: isMuted,
            onTap: canTap ? () => card.maxCount > 1 ? actions.onStep(card.id, 1) : actions.onPick(card.id) : null,
            child: Semantics(button: true, selected: isPicked, enabled: canTap, child: body),
          );
        },
      ),
    );
  }

  /// The tile's contents and its height; [muted] is the text color of an inert tile.
  (Widget, double) _body(BuildContext context, ToyLook look, Color? muted) {
    final cost = card.cost;
    final isPicked = round.pickedId == card.id;
    final bolts = shop?.bolts;
    if (card.id == stopSaveId) return (_saveBody(look, muted), railTileHeightPx);
    final rival = gateTargetOfCard(card.id);
    final seat = rival == null ? null : seatOf?.call(rival);
    if (seat != null) {
      // The rival is the face; the name is only its semantics label.
      return (
        Padding(
          padding: const EdgeInsets.all(ToySizes.space4),
          child: Center(
            child: CityFace(
              key: Key('railFace-${card.id}'),
              seat: seat,
              name: card.title,
              size: math.max(cityFaceFramePx(context), _pickFaceMinPx),
              absent: muted != null,
            ),
          ),
        ),
        railTallTileHeightPx,
      );
    }
    final lines = <String>[];
    Color? needColor;
    var title = card.title;
    if (card.id == stopBuildId && shop?.nextTileGated == true) {
      lines.addAll([MapShopText.noTile, if (cost != null) MapShopText.bolts(cost)]);
    } else if (!card.enabled && cost != null && bolts != null && card.id == stopBuildId) {
      lines.add(MapShopText.needBolts(cost));
      needColor = look.colors.ink;
    } else if (card.id == stopRoadworksId) {
      lines.add(MapShopText.free);
    } else if (cost != null) {
      final count = isPicked ? round.count : 1;
      if (isPicked) title = choiceCardLabel(card, round.count);
      lines.add(MapShopText.bolts(cost * count));
    }
    final height = lines.length > 1 ? railTallTileHeightPx + 16 : railTallTileHeightPx;
    return (
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space4, vertical: ToySizes.space4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RailText(title, size: railBigTextPx, color: muted, maxLines: 2),
            for (final line in lines) RailText(line, size: railSmallTextPx, isSoft: true, color: needColor ?? muted),
          ],
        ),
      ),
      height,
    );
  }

  Widget _saveBody(ToyLook look, Color? muted) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: muted == null ? look.colors.star : Color.alphaBlend(look.colors.paper.withValues(alpha: 0.35), muted),
          border: Border.all(width: 2, color: muted ?? look.colors.ink),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          child: Center(
            child: Text(
              MapShopText.saveBonus(saveBonus),
              style: look.type.body.copyWith(fontSize: railSmallTextPx, color: muted ?? look.colors.ink),
            ),
          ),
        ),
      ),
      const SizedBox(width: ToySizes.space8),
      Flexible(
        child: RailText(MapShopText.save, size: railBigTextPx, color: muted),
      ),
    ],
  );
}
