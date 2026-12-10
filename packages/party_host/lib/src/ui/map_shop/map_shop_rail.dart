import 'dart:async';

import 'package:flutter/material.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;
import 'package:toy_look/toy_look.dart';

import '../../city/stop_cards.dart' show stopBuildId, stopRoadworksId;
import '../../text/phone_text.dart';
import 'map_shop_cards.dart';
import 'map_shop_round.dart';
import 'map_shop_text.dart';

const _gapPx = 2.0;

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
    this.saveBonus = 2,
  });

  /// The night's save bonus, shown on the Save coin.
  final int saveBonus;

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
      if (shop != null) RailBoltsTile(bolts: shop!.bolts),
      for (final card in round.cards)
        if (!(gated && card.id == stopRoadworksId)) ...[
          CardTile(card: card, round: round, shop: shop, inert: locked, actions: actions, saveBonus: saveBonus),
          if (card.id == stopBuildId && picked == stopBuildId && !gated && !locked) _lessTile(),
        ],
    ];
    return Column(
      key: const Key('mapShopRail'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _TimerTile(round: round)),
            if (onDots != null) ...[
              const SizedBox(width: _gapPx),
              Expanded(
                child: RailDotsTile(isOpen: isMenuOpen, onTap: onDots!),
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
          const _LockedTag(),
          const SizedBox(height: _gapPx),
          RailTile(
            key: const Key('railUndo'),
            height: railTallTileHeightPx,
            onTap: actions.onUndo,
            child: const Center(child: RailText(MapShopText.undo, size: railBigTextPx)),
          ),
        ] else
          _LockTile(onTap: actions.onLock),
      ],
    );
  }

  /// Less: takes one Build back, and at one Build clears the pick.
  Widget _lessTile() => Padding(
    padding: const EdgeInsets.only(top: _gapPx),
    child: RailTile(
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
  );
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
          RailText(PhoneText.choicesLockIn, size: railBigTextPx),
        ],
      ),
    );
  }
}

/// The time left, counted on the phone's own clock, in a ring over its label.
class _TimerTile extends StatefulWidget {
  const _TimerTile({required this.round});

  final MapShopRound round;

  @override
  State<_TimerTile> createState() => _TimerTileState();
}

class _TimerTileState extends State<_TimerTile> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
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
    final leftMs = widget.round.leftMs();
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
                  style: look.type.button.copyWith(fontSize: 14.4, color: look.colors.ink, height: 1),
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
