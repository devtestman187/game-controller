import 'dart:async';

import 'package:flutter/material.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;
import 'package:toy_look/toy_look.dart';

import '../../city/stop_cards.dart' show stopBuildId, stopRoadworksId, stopSaveId;
import '../../text/phone_text.dart';
import '../opening_scrim.dart' show openingScrimColor;
import 'map_shop_cards.dart';
import 'map_shop_round.dart';
import 'map_shop_text.dart';

const _gapPx = 2.0;

/// The gap between the rail's tiles, for a layout that points at one of them.
const railGapPx = _gapPx;

/// The Bolts and the countdown tick: the rail reads the clock again once a second.
const _tickMs = 1000;

/// The floating rail of the map shop (joined-mockups A1d to A5d): the timer and the three dots, the Bolts, the cards
/// (Build with its count, Less, Save, Roadworks), and Lock in at the bottom, which becomes "Locked in" and Undo once
/// pressed. A gated next tile shows Open gate and Save only. The gate pick shows its cards and no Bolts row.
///
/// Picks, counts and the lock go out through [actions].
class MapShopRail extends StatelessWidget {
  const MapShopRail({
    super.key,
    required this.round,
    required this.shop,
    required this.actions,
    required this.isMenuOpen,
    required this.onDots,
    required this.saveBonus,
    this.fixedLeftMs,
    this.litTiles,
    this.seatOf,
  });

  /// The seat a rival's face is drawn for on the gate pick's buttons, or null (or a null answer) to keep the name.
  final int? Function(String playerId)? seatOf;

  /// The night's save bonus, shown on the Save coin.
  final int saveBonus;

  /// A fixed time left, in milliseconds, for the timer tile: it draws its ring from this value and starts no timer.
  /// Null (every real shop) means the tile reads the round's clock once a second.
  final int? fixedLeftMs;

  /// The ids of the tiles left lit (the tiles' key names, such as `railBolts`). Every other tile gets the night scrim
  /// laid over it, and the lit ones a focus ring. Null (every real shop) dims nothing.
  final Set<String>? litTiles;

  Widget _dress(String id, Widget tile) {
    final lit = litTiles;
    if (lit == null) return tile;
    return _DressedTile(id: id, isLit: lit.contains(id), child: tile);
  }

  static String _cardTileId(String cardId) => switch (cardId) {
    stopBuildId => 'railBuild',
    stopSaveId => 'railSave',
    stopRoadworksId => 'railRoadworks',
    _ => 'railCard-$cardId',
  };

  final MapShopRound round;
  final MapShopActions actions;

  /// The seat's shop block, or null on the gate pick.
  final ChoiceShop? shop;

  final bool isMenuOpen;

  /// The dots' tap, or null for a rail with no dots (the TV's, which has no menu behind them).
  final VoidCallback? onDots;

  @override
  Widget build(BuildContext context) {
    final locked = round.locked;
    final gated = shop?.nextTileGated ?? false;
    final picked = round.pickedId;
    final tiles = <Widget>[
      if (shop != null) _dress('railBolts', RailBoltsTile(bolts: shop!.bolts)),
      for (final card in round.cards)
        if (!(gated && card.id == stopRoadworksId)) ...[
          _dress(
            _cardTileId(card.id),
            CardTile(
              card: card,
              round: round,
              shop: shop,
              inert: locked,
              actions: actions,
              saveBonus: saveBonus,
              seatOf: seatOf,
            ),
          ),
          if (card.id == stopBuildId && picked == stopBuildId && !gated && !locked) _lessTile(),
        ],
    ];
    return Column(
      key: const Key('mapShopRail'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _dress('railTimer', _TimerTile(round: round, fixedLeftMs: fixedLeftMs)),
            ),
            if (onDots != null) ...[
              const SizedBox(width: _gapPx),
              Expanded(
                child: _dress('railDots', RailDotsTile(isOpen: isMenuOpen, onTap: onDots!)),
              ),
            ],
          ],
        ),
        const SizedBox(height: _gapPx),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final tile in tiles) ...[tile, const SizedBox(height: _gapPx)],
              ],
            ),
          ),
        ),
        if (locked) ...[
          _dress('railLockedTag', const _LockedTag()),
          const SizedBox(height: _gapPx),
          _dress(
            'railUndo',
            RailTile(
              key: const Key('railUndo'),
              height: railTallTileHeightPx,
              onTap: actions.onUndo,
              child: const Center(child: RailText(MapShopText.undo, size: railBigTextPx)),
            ),
          ),
        ] else
          _dress('railLock', _LockTile(onTap: actions.onLock)),
      ],
    );
  }

  /// Less: takes one Build back, and at one Build clears the pick.
  Widget _lessTile() => Padding(
    padding: const EdgeInsets.only(top: _gapPx),
    child: _dress(
      'railLess',
      RailTile(
        key: const Key('railLess'),
        height: railTileHeightPx,
        onTap: () => round.count > 1 ? actions.onStep(stopBuildId, -1) : actions.onPick(stopBuildId),
        child: const Row(
          children: [
            SizedBox(width: ToySizes.space8),
            Icon(Icons.remove, size: 20),
            Expanded(
              child: Center(child: RailText(MapShopText.less, size: railBigTextPx)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A tile of a rail with [MapShopRail.litTiles]: an unlit one gets the night scrim over it, a lit one a focus ring.
/// Both overlays ignore taps and are keyed `railScrim-<id>` and `railRing-<id>`.
class _DressedTile extends StatelessWidget {
  const _DressedTile({required this.id, required this.isLit, required this.child});

  final String id;
  final bool isLit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(ToySizes.cardCorner);
    return Stack(
      // Pass the slot's constraints on, so the tile fills it exactly as it does undressed.
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: isLit
                ? DecoratedBox(
                    key: Key('railRing-$id'),
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: ToyLookScope.of(context).colors.focus, width: ToySizes.focusRing),
                    ),
                  )
                : ClipRRect(
                    key: Key('railScrim-$id'),
                    borderRadius: radius,
                    child: const ColoredBox(color: openingScrimColor),
                  ),
          ),
        ),
      ],
    );
  }
}

/// The Bolts the seat holds, as the rail's first tile.
class RailBoltsTile extends StatelessWidget {
  const RailBoltsTile({super.key, required this.bolts});

  final int bolts;

  @override
  Widget build(BuildContext context) => RailTile(
    key: const Key('railBolts'),
    height: railTileHeightPx,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.bolt, size: 22),
        const SizedBox(width: ToySizes.space4),
        Flexible(child: RailText(MapShopText.bolts(bolts), size: railBigTextPx)),
      ],
    ),
  );
}

/// "Locked in": the green card with a check (joined-mockups A3d), above Undo.
class _LockedTag extends StatelessWidget {
  const _LockedTag();

  @override
  Widget build(BuildContext context) => RailTile(
    key: const Key('railLockedTag'),
    height: railTallTileHeightPx,
    fill: ToyLookScope.of(context).colors.good,
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.check_circle_outline, size: 22),
        RailText(MapShopText.lockedIn, size: railSmallTextPx),
      ],
    ),
  );
}

class _LockTile extends StatelessWidget {
  const _LockTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return RailTile(
      key: const Key('railLock'),
      height: railTallTileHeightPx,
      fill: look.colors.good,
      onTap: onTap,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock, size: 20),
          RailText(PhoneText.railReady, size: railBigTextPx),
        ],
      ),
    );
  }
}

/// The time left, counted on the phone's own clock, in a ring over its label.
class _TimerTile extends StatefulWidget {
  const _TimerTile({required this.round, this.fixedLeftMs});

  final MapShopRound round;

  /// The time left to draw, with no timer started, or null to tick on the round's clock.
  final int? fixedLeftMs;

  @override
  State<_TimerTile> createState() => _TimerTileState();
}

class _TimerTileState extends State<_TimerTile> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    if (widget.fixedLeftMs != null) return;
    _tick = Timer.periodic(const Duration(milliseconds: _tickMs), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final leftMs = widget.fixedLeftMs ?? widget.round.leftMs();
    final seconds = (leftMs / _tickMs).ceil();
    return RailTile(
      key: const Key('railTimer'),
      height: railTallTileHeightPx,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: look.colors.good, width: 3),
            ),
            child: SizedBox.square(
              dimension: 30,
              child: Center(
                child: Text(
                  '$seconds',
                  style: look.type.button.copyWith(fontSize: railSmallTextPx, color: look.colors.ink, height: 1),
                ),
              ),
            ),
          ),
          RailText(widget.round.isPaused ? MapShopText.paused : MapShopText.time, size: railSmallTextPx),
        ],
      ),
    );
  }
}

/// The three dots that open the host menu.
class RailDotsTile extends StatelessWidget {
  const RailDotsTile({super.key, required this.isOpen, required this.onTap});

  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return RailTile(
      key: const Key('railDots'),
      height: railTallTileHeightPx,
      fill: isOpen ? look.colors.caution : null,
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: look.colors.ink, shape: BoxShape.circle),
                  child: const SizedBox.square(dimension: 7),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
