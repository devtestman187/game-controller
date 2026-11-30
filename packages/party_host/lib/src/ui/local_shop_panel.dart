import 'package:flutter/widgets.dart';
import 'package:protocol/protocol.dart';
import 'package:toy_look/toy_look.dart';

import '../text/shop_text.dart';
import 'host_frame.dart';
import 'local_shop_card.dart';

/// The panel height, in frame px, under which the panel is compact: cards lie two to a row with a title and one line,
/// the road strip keeps only its cells and the title shares a row with the balance, so three cards fit a landscape
/// phone at once, where one column would push the last card out of sight.
const localShopCompactHeightPx = 400.0;

/// The host phone's own shop beside the map (M17 stop3b): its cards, a lock in button, and once locked a
/// change button. It takes the width and height it is given and scrolls its cards when they do not fit.
///
/// It holds no state: the caller keeps the pick and the lock and answers [onPick], [onLock] and [onChange].
class LocalShopPanel extends StatelessWidget {
  /// Creates the panel for [cards], with [pickedId] picked [pickedCount] times and [locked] once locked in.
  const LocalShopPanel({
    super.key,
    this.title = ShopText.yourShop,
    required this.cards,
    required this.pickedId,
    required this.pickedCount,
    required this.locked,
    required this.onPick,
    required this.onLock,
    required this.onChange,
    this.bolts,
    this.tilesLeft,
    this.road,
  });

  /// The Bolts the player holds, shown as a balance line over the cards; null shows no line.
  final int? bolts;

  /// The tiles the player has left to build; at 0 a greyed card says the road is finished before it names Bolts.
  /// Null when the caller does not know, and then the Bolts reason is used as before.
  final int? tilesLeft;

  /// The road strip shown above the cards (key `localRoadStrip` on the strip itself); null shows none.
  final Widget? road;

  /// The heading: "Your shop" for the build round, "Gate a rival" for the gate pick.
  final String title;

  /// The cards on offer; each shows as `localShopCard-<id>`.
  final List<ChoiceCard> cards;

  /// The id of the picked card, or null when none is picked.
  final String? pickedId;

  /// How many of the picked card are taken; read only while [pickedId] is set.
  final int pickedCount;

  /// Whether the pick is locked in: the cards then ignore taps and the change button shows.
  final bool locked;

  /// Called with a card's id and the count a tap makes: 1 for a new pick, then one more per tap up to the
  /// card's maxCount, wrapping to 1.
  final void Function(String id, int count) onPick;

  /// Called when the lock in button is tapped.
  final VoidCallback onLock;

  /// Called when the change button is tapped, to take the lock off.
  final VoidCallback onChange;

  void _tap(ChoiceCard card) {
    final next = card.id == pickedId && card.maxCount > 1 ? pickedCount % card.maxCount + 1 : 1;
    onPick(card.id, next);
  }

  /// Why [card] is greyed: the road is finished when no tile is left; else the Bolts it lacks when it has a cost and
  /// the balance is short; else the road is finished.
  String _reasonFor(ChoiceCard card) {
    final cost = card.cost;
    final held = bolts;
    if (tilesLeft != 0 && cost != null && held != null && held < cost) return ShopText.needBolts(cost, held);
    return ShopText.roadFinished;
  }

  Widget _cardTile(ChoiceCard card, {bool isCompact = false}) => LocalShopCard(
    isCompact: isCompact,
    key: Key('localShopCard-${card.id}'),
    card: card,
    picked: card.id == pickedId,
    count: pickedCount,
    reason: card.enabled ? null : _reasonFor(card),
    onTap: locked || !card.enabled ? null : () => _tap(card),
  );

  Widget _oneColumn() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final card in cards)
        Padding(
          padding: const EdgeInsets.only(bottom: ToySizes.space8),
          child: _cardTile(card),
        ),
    ],
  );

  /// The cards two to a row, so a short panel shows them all at once.
  Widget _twoColumns() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < cards.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: ToySizes.space8),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _cardTile(cards[i], isCompact: true)),
                const SizedBox(width: ToySizes.space8),
                Expanded(
                  child: i + 1 < cards.length ? _cardTile(cards[i + 1], isCompact: true) : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _header(BuildContext context, {required bool isCompact}) {
    final look = ToyLookScope.of(context);
    final held = bolts;
    final heading = Text(
      title,
      overflow: isCompact ? TextOverflow.ellipsis : null,
      style: localShopStyle(context, ToyType.frame.button, look.colors.onBackground),
    );
    if (isCompact) {
      return Row(
        children: [
          Flexible(child: heading),
          if (held != null) ...[const SizedBox(width: ToySizes.space8), Flexible(child: _BalanceLine(bolts: held))],
        ],
      );
    }
    // A wrap, not a row: the balance moves under the title when the two do not fit side by side.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: ToySizes.space8,
      children: [
        heading,
        if (held != null) _BalanceLine(bolts: held),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final strip = road;
    final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
    final buttonHeight = look.sizes.buttonHeight < localShopMinTapDp / scale
        ? localShopMinTapDp / scale
        : look.sizes.buttonHeight;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < localShopCompactHeightPx;
        return LocalShopCompactScope(
          isCompact: isCompact,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context, isCompact: isCompact),
              const SizedBox(height: ToySizes.space8),
              if (strip != null) ...[strip, const SizedBox(height: ToySizes.space8)],
              Expanded(child: SingleChildScrollView(child: isCompact ? _twoColumns() : _oneColumn())),
              const SizedBox(height: ToySizes.space8),
              _PanelButton(
                key: Key(locked ? 'localShopChange' : 'localShopLock'),
                label: locked ? ShopText.change : ShopText.lockIn,
                height: buttonHeight,
                fill: locked ? look.colors.caution : look.colors.good,
                onTap: locked ? onChange : onLock,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The "You have N Bolts" line over the cards.
class _BalanceLine extends StatelessWidget {
  const _BalanceLine({required this.bolts});

  final int bolts;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Text(
      ShopText.youHaveBolts(bolts),
      key: const Key('localShopBalance'),
      overflow: TextOverflow.ellipsis,
      style: localShopStyle(context, ToyType.frame.body, look.colors.onBackground),
    );
  }
}

/// The lock in or change button: a full-width tile at least the look's button height and 48 real dp high.
class _PanelButton extends StatelessWidget {
  const _PanelButton({super.key, required this.label, required this.height, required this.fill, required this.onTap});

  final String label;
  final double height;
  final Color fill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
            borderRadius: BorderRadius.circular(ToySizes.cardCorner),
          ),
          child: Text(label, style: localShopStyle(context, ToyType.frame.button, look.colors.ink)),
        ),
      ),
    );
  }
}
