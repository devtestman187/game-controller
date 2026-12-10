import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/party_host.dart' show PhoneText, ToyLookScope, ToySizes;
import 'package:protocol/protocol.dart' show ControllerButton;

import '../layout_corner.dart';
import '../providers.dart';
import 'corner_insets.dart';
import 'link_banner.dart';
import 'map_shop_view.dart' show joinedMapProvider;
import 'party_menu.dart';
import 'status_pill.dart';

/// The two buttons that replace the top bar (topbar1): Pause, only over a game, and the three dots that open the one menu
/// ([PartyMenu]). Both are 50 by 50, 4 px from the top and 8 px from the right of the safe area, on every screen and on
/// the tablet. A red dot on the three dots says the link is down. The status pill (badge and game status) stands at the
/// top center with them. Nothing is drawn on a map screen, which has its own rail and dots, or under a result card,
/// which covers the screen.
class FloatingCorner extends ConsumerStatefulWidget {
  const FloatingCorner({super.key, this.tooSmall = false});

  /// The window is too small for the screen, so only the message is drawn: no map and no result card stand there to
  /// explain a missing corner, and the menu must stay reachable.
  final bool tooSmall;

  @override
  ConsumerState<FloatingCorner> createState() => _FloatingCornerState();
}

class _FloatingCornerState extends ConsumerState<FloatingCorner> {
  bool _open = false;

  void _close() => setState(() => _open = false);

  @override
  Widget build(BuildContext context) {
    final onMap = ref.watch(party.mapScreenProvider) || ref.watch(joinedMapProvider) != null;
    final onLobby = ref.watch(party.lobbyScreenProvider);
    final covered = ref.watch(viewResultProvider) != null;
    // In the too-small window neither is drawn, though the providers may still hold a map or a result.
    if (!widget.tooSmall && (onMap || covered)) return const SizedBox.shrink();
    final pause = ref.watch(cornerInsetsProvider).pause;
    // The link is down: a red dot on the dots, the pill gives way to the banner, and a joined phone's Pause is greyed (a
    // host phone still runs the game, so its Pause stays live).
    final loss = ref.watch(linkLossProvider);
    final linkDown = loss != null;
    final pauseLive = loss == null || loss.hosting;
    // Over a game the controls take the saved opacity, and these two buttons follow them.
    final opacity = ref.watch(showsGameProvider) ? ref.watch(controlsSettingsProvider).opacity : 1.0;
    return Stack(
      children: [
        // The badge and the game's status, between the buttons and the pad's squares; the menu covers it. The host's
        // lobby shows the player as the chip beside the code, so the pill is not drawn over it.
        if (!linkDown && !onLobby) const Positioned.fill(child: StatusPill()),
        if (_open) Positioned.fill(child: PartyMenu(onClose: _close)),
        Positioned(
          top: cornerTopPx,
          right: cornerRightPx,
          child: Opacity(
            opacity: opacity,
            child: Row(
              key: const Key('floatingCorner'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (pause) ...[_PauseButton(live: pauseLive), const SizedBox(width: cornerGapPx)],
                _DotsButton(linkDown: linkDown, onTap: () => setState(() => _open = !_open)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A 50 by 50 paper button with an ink edge, the look's own.
class _CornerButton extends StatelessWidget {
  const _CornerButton({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: look.colors.paper,
          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
          border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
        ),
        child: Center(child: Icon(icon, color: look.colors.ink)),
      ),
    );
  }
}

/// Start, which the game calls Pause, as a floating button: the pad's own Start press, so the game decides what it does.
/// Its label is the game's own word for Start.
class _PauseButton extends ConsumerWidget {
  const _PauseButton({required this.live});

  /// False greys the button and takes no touch: a joined phone with no link has nobody to pause.
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pad = ref.read(padProvider.notifier);
    final label = ref.watch(gameLayoutProvider).labels[ControllerButton.start] ?? 'Pause';
    final button = SizedBox(
      key: const Key('floatingPause'),
      width: cornerButtonPx,
      height: cornerButtonPx,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => pad.button(e.pointer, ControllerButton.start),
        onPointerUp: (e) => pad.up(e.pointer),
        onPointerCancel: (e) => pad.up(e.pointer),
        child: _CornerButton(icon: Icons.pause, label: label),
      ),
    );
    return live ? button : Opacity(opacity: 0.4, child: IgnorePointer(child: button));
  }
}

/// The three dots: a tap opens or closes the menu.
class _DotsButton extends StatelessWidget {
  const _DotsButton({required this.linkDown, required this.onTap});

  final bool linkDown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return SizedBox(
      key: const Key('floatingDots'),
      width: cornerButtonPx,
      height: cornerButtonPx,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            const Positioned.fill(
              child: _CornerButton(icon: Icons.more_horiz, label: PhoneText.more),
            ),
            if (linkDown)
              Positioned(
                top: 5,
                right: 5,
                child: DecoratedBox(
                  key: const Key('linkDownDot'),
                  decoration: BoxDecoration(
                    color: look.colors.bad,
                    shape: BoxShape.circle,
                    border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
                  ),
                  child: const SizedBox.square(dimension: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
