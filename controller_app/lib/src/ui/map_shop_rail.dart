import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart'
    show PhoneText, ToyLook, ToyLookScope, ToySizes, stopBuildId, stopRoadworksId, stopSaveId;
import 'package:protocol/protocol.dart' show ChoiceCard, ChoiceShop;

import '../providers.dart';
import 'choices_result.dart' show choiceCardLabel;
import 'map_shop_text.dart';

/// The rail's tile heights, in logical pixels (joined-mockups): every tile is a thumb-sized target of at least 48.
const _tileHeightPx = 48.0;
const _tallTileHeightPx = 56.0;
const _gapPx = 2.0;

/// The text sizes of the rail: 17 for the Bolts row, 14.5 for the small lines (no text under 14.4 in the mock-ups).
const _bigTextPx = 17.0;
const _smallTextPx = 14.5;

/// How much of a greyed or inert tile shows through.
const _dimmedOpacity = 0.45;

/// How strong the picked tile's green tint is over the paper.
const _pickedTintAlpha = 0.35;

/// The Bolts and the countdown tick: the rail reads the clock again once a second.
const _tickMs = 1000;

/// The floating rail of the map shop (joined-mockups A1d to A5d): the timer and the three dots, the Bolts, the cards
/// (Build with its count, Less, Save, Roadworks), and Lock in at the bottom, which becomes "Locked in" and Undo once
/// pressed. A gated next tile shows Open gate and Save only. The gate pick shows its cards and no Bolts row.
///
/// Picks and the lock go through [choicesProvider], as today's plain screen does.
class MapShopRail extends ConsumerWidget {
  const MapShopRail({super.key, required this.state, required this.shop, required this.isMenuOpen, required this.onDots});

  final ChoicesState state;

  /// The seat's shop block, or null on the gate pick.
  final ChoiceShop? shop;

  final bool isMenuOpen;
  final VoidCallback onDots;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(choicesProvider.notifier);
    final locked = state.locked;
    final gated = shop?.nextTileGated ?? false;
    final picked = state.picked;
    final tiles = <Widget>[
      if (shop != null) _BoltsTile(bolts: shop!.bolts),
      for (final card in state.message.cards)
        if (!(gated && card.id == stopRoadworksId)) ...[
          _CardTile(card: card, state: state, shop: shop, inert: locked),
          if (card.id == stopBuildId && picked == stopBuildId && !gated && !locked) _lessTile(notifier),
        ],
    ];
    return Column(
      key: const Key('mapShopRail'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _TimerTile(state: state)),
            const SizedBox(width: _gapPx),
            Expanded(child: _DotsTile(isOpen: isMenuOpen, onTap: onDots)),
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
          const RailTile(
            key: Key('railLockedTag'),
            height: _tallTileHeightPx,
            child: Center(child: _RailText(MapShopText.lockedIn, size: _smallTextPx)),
          ),
          const SizedBox(height: _gapPx),
          RailTile(
            key: const Key('railUndo'),
            height: _tallTileHeightPx,
            onTap: notifier.undo,
            child: const Center(child: _RailText(MapShopText.undo, size: _bigTextPx)),
          ),
        ] else
          _LockTile(onTap: notifier.lock),
      ],
    );
  }

  /// Less: takes one Build back, and at one Build clears the pick.
  Widget _lessTile(ChoicesNotifier notifier) => Padding(
    padding: const EdgeInsets.only(top: _gapPx),
    child: RailTile(
      key: const Key('railLess'),
      height: _tileHeightPx,
      onTap: () => state.count > 1 ? notifier.step(stopBuildId, -1) : notifier.pick(stopBuildId),
      child: const Row(
        children: [
          SizedBox(width: ToySizes.space8),
          Icon(Icons.remove, size: 20),
          Expanded(child: Center(child: _RailText(MapShopText.less, size: _bigTextPx))),
        ],
      ),
    ),
  );
}

/// One rounded paper tile of the rail: at least [height] high, a tap target when [onTap] is given.
class RailTile extends StatelessWidget {
  const RailTile({
    super.key,
    required this.child,
    required this.height,
    this.onTap,
    this.fill,
    this.ring,
    this.isDimmed = false,
  });

  final Widget child;
  final double height;
  final VoidCallback? onTap;
  final Color? fill;

  /// The picked tile's gold ring, or null.
  final Color? ring;

  /// Whether the tile is greyed (inert or unaffordable).
  final bool isDimmed;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final tile = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap ?? () {},
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill ?? look.colors.paper,
            border: Border.all(color: ring ?? look.colors.ink, width: look.sizes.outlineWidth * (ring == null ? 1 : 2)),
            borderRadius: BorderRadius.circular(ToySizes.cardCorner),
          ),
          child: child,
        ),
      ),
    );
    return isDimmed ? Opacity(opacity: _dimmedOpacity, child: tile) : tile;
  }
}

/// A line of the rail's text in the look's ink.
class _RailText extends StatelessWidget {
  const _RailText(this.text, {required this.size, this.isSoft = false});

  final String text;
  final double size;
  final bool isSoft;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: look.type.button.copyWith(fontSize: size, color: isSoft ? look.colors.inkSoft : look.colors.ink),
    );
  }
}

class _BoltsTile extends StatelessWidget {
  const _BoltsTile({required this.bolts});

  final int bolts;

  @override
  Widget build(BuildContext context) => RailTile(
    key: const Key('railBolts'),
    height: _tileHeightPx,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.bolt, size: 22),
        const SizedBox(width: ToySizes.space4),
        Flexible(child: _RailText(MapShopText.bolts(bolts), size: _bigTextPx)),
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
      height: _tallTileHeightPx,
      fill: look.colors.good,
      onTap: onTap,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock, size: 20),
          _RailText(PhoneText.choicesLockIn, size: _bigTextPx),
        ],
      ),
    );
  }
}

/// The time left, counted on the phone's own clock, in a ring over its label.
class _TimerTile extends ConsumerStatefulWidget {
  const _TimerTile({required this.state});

  final ChoicesState state;

  @override
  ConsumerState<_TimerTile> createState() => _TimerTileState();
}

class _TimerTileState extends ConsumerState<_TimerTile> {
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
    final leftMs = widget.state.remainingMs(ref.read(clientProvider).nowMs);
    final seconds = (leftMs / _tickMs).ceil();
    return RailTile(
      key: const Key('railTimer'),
      height: _tallTileHeightPx,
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
          _RailText(widget.state.isPaused ? MapShopText.paused : MapShopText.time, size: _smallTextPx),
        ],
      ),
    );
  }
}

class _DotsTile extends StatelessWidget {
  const _DotsTile({required this.isOpen, required this.onTap});

  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return RailTile(
      key: const Key('railDots'),
      height: _tallTileHeightPx,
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

/// One card of the round as a tile: Build with its count and cost (Open gate when gated, greyed with what it needs
/// when the Bolts fall short), Save with its coin, Roadworks, or a plain tile for any other card (the gate pick's
/// rivals). A tap on a counted card adds one; on any other card it picks or clears it.
class _CardTile extends ConsumerWidget {
  const _CardTile({required this.card, required this.state, required this.shop, required this.inert});

  final ChoiceCard card;
  final ChoicesState state;
  final ChoiceShop? shop;
  final bool inert;

  Key get _key => switch (card.id) {
    stopBuildId => const Key('railBuild'),
    stopSaveId => const Key('railSave'),
    stopRoadworksId => const Key('railRoadworks'),
    _ => Key('railCard-${card.id}'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final notifier = ref.read(choicesProvider.notifier);
    final isPicked = state.picked == card.id;
    final canTap = card.enabled && !inert;
    final (body, height) = _body(look);
    final tile = RailTile(
      height: height,
      fill: isPicked ? Color.alphaBlend(look.colors.good.withValues(alpha: _pickedTintAlpha), look.colors.paper) : null,
      ring: isPicked ? look.colors.caution : null,
      isDimmed: !card.enabled || inert,
      onTap: canTap ? () => card.maxCount > 1 ? notifier.step(card.id, 1) : notifier.pick(card.id) : null,
      child: Semantics(button: true, selected: isPicked, enabled: canTap, child: body),
    );
    return SizedBox(key: _key, child: tile);
  }

  /// The tile's contents and its height.
  (Widget, double) _body(ToyLook look) {
    final cost = card.cost;
    final isPicked = state.picked == card.id;
    final bolts = shop?.bolts;
    if (card.id == stopSaveId) return (_saveBody(look), _tileHeightPx);
    final lines = <String>[];
    var title = card.title;
    if (card.id == stopBuildId && shop?.nextTileGated == true) {
      lines.addAll([MapShopText.noTile, if (cost != null) MapShopText.bolts(cost)]);
    } else if (!card.enabled && cost != null && bolts != null && card.id == stopBuildId) {
      lines.addAll([MapShopText.need(cost), MapShopText.have(bolts)]);
    } else if (card.id == stopRoadworksId) {
      lines.add(MapShopText.free);
    } else if (cost != null) {
      final count = isPicked ? state.count : 1;
      if (isPicked) title = choiceCardLabel(card, state.count);
      lines.add(MapShopText.bolts(cost * count));
    }
    final height = lines.length > 1 ? _tallTileHeightPx + 16 : _tallTileHeightPx;
    return (
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space4, vertical: ToySizes.space4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _RailText(title, size: _bigTextPx),
            for (final line in lines) _RailText(line, size: _smallTextPx, isSoft: true),
          ],
        ),
      ),
      height,
    );
  }

  Widget _saveBody(ToyLook look) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: look.colors.caution,
          border: Border.all(width: 2),
        ),
        child: const SizedBox.square(
          dimension: 28,
          child: Center(child: Text(MapShopText.saveBonus, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
        ),
      ),
      const SizedBox(width: ToySizes.space8),
      const Flexible(child: _RailText(MapShopText.save, size: _bigTextPx)),
    ],
  );
}
