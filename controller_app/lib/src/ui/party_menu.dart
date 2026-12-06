import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/party_host.dart' show PhoneText, ToyLookScope, ToySizes, askToEndNight;

import '../host/hosting.dart';
import '../providers.dart';
import 'connect_screen.dart' show openConnect;
import 'corner_insets.dart';
import 'diagnostics_screen.dart';
import 'host_menu_parts.dart';
import 'party_menu_items.dart';
import 'settings_screen.dart';

/// The card's width in device pixels (maphome-mockups P1m: 340 wide).
const _cardWidthPx = 340.0;

/// Where the card stands under the floating dots: its top (the corner's bottom and a gap), and the dots' middle from the
/// screen's right edge (8 + half of 50).
const partyMenuTopPx = 64.0;
const partyMenuRightPx = 8.0;
const partyMenuDotsMiddlePx = 33.0;

/// The one menu behind the three dots, on every screen of a host phone and a joined phone (topbar1): it replaces the top
/// bar's chip, mode picker, "More" menu and Start. A card under the dots with a small pointer up to it; a tap outside
/// calls [onClose]. The left column says how things are (the code and address or the connection, the mode and its Tune
/// row) and ends in Stop hosting; the right column acts (Pause, New code, Settings, Diagnostics, End night, Leave game).
/// Which rows show is the plan's table: hosting or not, a round or not, a night or not, a pad here or not.
///
/// [top] and [right] place the card, and [pointerRight] is the dots' middle from the right edge, in the coordinates of the
/// box the menu is drawn in: the defaults are the floating dots on the phone's screen; a map screen's rail passes its own.
class PartyMenu extends ConsumerWidget {
  const PartyMenu({
    super.key,
    required this.onClose,
    this.top = partyMenuTopPx,
    this.right = partyMenuRightPx,
    this.pointerRight = partyMenuDotsMiddlePx,
  });

  final VoidCallback onClose;
  final double top;
  final double right;
  final double pointerRight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final host = ref.watch(hostingProvider);
    final hosting = host != null && host.live;
    final playsHere = !hosting || host.playsHere;
    final night = hosting && ref.watch(party.partyNightProvider) != null;
    final pause = playsHere && ref.watch(pauseShownProvider);
    final room = menuPx(context, 8);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(key: const Key('partyMenuScrim'), behavior: HitTestBehavior.opaque, onTap: onClose),
        ),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(top: top, right: right, bottom: room),
            child: Align(
              alignment: Alignment.topRight,
              child: DecoratedBox(
                key: const Key('partyMenu'),
                decoration: BoxDecoration(
                  color: look.colors.paper,
                  borderRadius: BorderRadius.circular(ToySizes.cardCorner),
                  border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
                ),
                child: SizedBox(
                  width: menuPx(context, _cardWidthPx),
                  // Taller than the room under the dots (a small phone with every row): the card scrolls, never overflows.
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(menuPx(context, 10)),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _left(context, ref, hosting: hosting, playsHere: playsHere),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: menuPx(context, 8)),
                            child: VerticalDivider(width: 1, thickness: 1, color: look.colors.inkSoft),
                          ),
                          SizedBox(
                            width: menuPx(context, 142),
                            child: _right(context, ref, hosting: hosting, night: night, pause: pause),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: top - menuPx(context, 9),
          right: pointerRight - menuPx(context, 9),
          child: const IgnorePointer(child: MenuPointer(key: Key('partyMenuPointer'))),
        ),
      ],
    );
  }

  Widget _left(BuildContext context, WidgetRef ref, {required bool hosting, required bool playsHere}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hosting) const PartyCodeRow(),
        PartyTvRow(onTap: hosting ? null : () => openConnectFromMenu(context, onClose)),
        if (playsHere) const PartyModeSection(),
        if (hosting) ...[
          SizedBox(height: menuPx(context, 8)),
          MenuRedButton(
            key: const Key('partyMenuStopHosting'),
            label: PhoneText.stopHosting,
            onTap: () => ref.read(hostingProvider.notifier).stop(),
          ),
        ],
      ],
    );
  }

  Widget _right(
    BuildContext context,
    WidgetRef ref, {
    required bool hosting,
    required bool night,
    required bool pause,
  }) {
    final host = ref.watch(hostingProvider);
    return Column(
      children: [
        if (pause)
          MenuButton(
            key: const Key('partyMenuPause'),
            label: pauseLabel(ref),
            onTap: () {
              onClose();
              pressStartFromMenu(ref);
            },
          ),
        if (hosting && host!.playsHere)
          MenuButton(key: const Key('partyMenuNewCode'), label: PhoneText.newCode, onTap: host.service.newPairingCode),
        MenuButton(
          key: const Key('partyMenuSettings'),
          label: PhoneText.settings,
          hasChevron: true,
          onTap: () {
            onClose();
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
          },
        ),
        MenuButton(
          key: const Key('partyMenuDiagnostics'),
          label: PhoneText.diagnostics,
          hasChevron: true,
          onTap: () {
            onClose();
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DiagnosticsScreen()));
          },
        ),
        // Asks first; a No leaves the menu up.
        if (night)
          MenuButton(
            key: const Key('partyMenuEndNight'),
            label: partyMenuEndNight,
            onTap: () => askToEndNight(context, ref),
          ),
        if (!hosting)
          MenuRedButton(
            key: const Key('partyMenuLeave'),
            label: PhoneText.leaveGame,
            onTap: () {
              onClose();
              // As the waiting card's Leave game: the player goes, the saved pairing stays, and Connect opens.
              ref.read(connectionActionsProvider).disconnect();
              openConnect(context);
            },
          ),
      ],
    );
  }
}
