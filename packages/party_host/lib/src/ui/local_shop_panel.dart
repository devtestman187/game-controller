import 'package:flutter/widgets.dart';
import 'package:protocol/protocol.dart';
import 'package:toy_look/toy_look.dart';

import '../text/shop_text.dart';
import 'host_frame.dart';
import 'local_shop_card.dart';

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
  });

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

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
    final buttonHeight = look.sizes.buttonHeight < localShopMinTapDp / scale
        ? localShopMinTapDp / scale
        : look.sizes.buttonHeight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: localShopStyle(context, ToyType.frame.button, look.colors.onBackground)),
        const SizedBox(height: ToySizes.space8),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final card in cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: ToySizes.space8),
                    child: LocalShopCard(
                      key: Key('localShopCard-${card.id}'),
                      card: card,
                      picked: card.id == pickedId,
                      count: pickedCount,
                      onTap: locked || !card.enabled ? null : () => _tap(card),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: ToySizes.space8),
        _PanelButton(
          key: Key(locked ? 'localShopChange' : 'localShopLock'),
          label: locked ? ShopText.change : ShopText.lockIn,
          height: buttonHeight,
          fill: locked ? look.colors.caution : look.colors.good,
          onTap: locked ? onChange : onLock,
        ),
      ],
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
