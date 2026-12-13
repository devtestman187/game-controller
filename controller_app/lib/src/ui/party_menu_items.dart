import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/party_host.dart' show MapShopText, PhoneText, ToyLookScope, ToySizes;
import 'package:protocol/protocol.dart' show ControllerButton;

import '../gyro.dart';
import '../providers.dart';
import 'bar_connection.dart' show ConnectionDot;
import 'connect_screen.dart' show openConnect;
import 'gyro_dialog.dart';
import 'host_menu_parts.dart';
import 'labels.dart';
import 'stick_dialog.dart';

/// The words the menu adds to the phone's own: what the bar had no word for.
const partyMenuPauseWord = 'Pause';
const partyMenuEndNight = 'End night';
const partyMenuCodeWord = 'Code';

/// The fake finger a menu row presses Start with: no real pointer has this id.
const _menuPointer = 0x7fffff00;

/// Presses Start and lets go, as a tap on the old bar's Start did: the game decides what it means (the host phone's own
/// pad pauses its round, a joined phone's press reaches the host).
void pressStartFromMenu(WidgetRef ref) {
  ref.read(padProvider.notifier)
    ..button(_menuPointer, ControllerButton.start)
    ..up(_menuPointer);
}

/// The Pause row's text: the game's own label for Start, or "Pause".
String pauseLabel(WidgetRef ref) => ref.watch(gameLayoutProvider).labels[ControllerButton.start] ?? partyMenuPauseWord;

/// A menu row is a fixed 52 menu px tall, so its two lines of type keep the look's size under a larger system text
/// scale (the row would otherwise overflow at 1.3 and more).
Widget _fixedRowText({required Widget child}) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1, child: child);

/// The pairing code and the address to type in, as the host chip's menu showed them.
class PartyCodeRow extends ConsumerWidget {
  const PartyCodeRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final state = ref.watch(party.hostStateProvider);
    final address = state.addresses.firstOrNull?.address;
    return SizedBox(
      key: const Key('partyMenuCode'),
      height: menuPx(context, 52),
      child: _fixedRowText(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$partyMenuCodeWord ${state.host.pairingCode}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: look.type.title.copyWith(fontSize: menuPx(context, 21), color: look.colors.ink),
            ),
            Text(
              address ?? PhoneText.noWifi,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: look.type.body.copyWith(fontSize: menuPx(context, 14), color: look.colors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

/// The connection row's second line as the approved picture has it: "Connected, 24 ms" (just "Connected" before the
/// first round trip is measured).
String menuLinkLine(int? rttMs) => rttMs == null ? MapShopText.connected : '${MapShopText.connected}, $rttMs ms';

/// The link's row: its dot, the host's name and under it whether it is connected. On a joined phone a tap on it is the
/// way into Connect; on a host phone it only says how the TV link is.
class PartyTvRow extends ConsumerWidget {
  const PartyTvRow({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final client = ref.watch(clientStateProvider);
    // "Try without a screen": no TV, and the row says so in the words the bar's chip had; a tap on it opens Connect.
    final demo = ref.watch(demoProvider) && !client.isConnected;
    final row = SizedBox(
      key: const Key('partyMenuTv'),
      height: menuPx(context, 52),
      child: _fixedRowText(
        child: Row(
          children: [
            const ConnectionDot(),
            const SizedBox(width: ToySizes.space8),
            Expanded(
              child: demo
                  ? Text(
                      PhoneText.demoLink,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: look.type.button.copyWith(fontSize: menuPx(context, 14), color: look.colors.ink),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          client.isConnected ? client.hostLabel : PhoneText.status(client.status),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: look.type.button.copyWith(fontSize: menuPx(context, 16), color: look.colors.ink),
                        ),
                        Text(
                          client.isConnected ? menuLinkLine(client.rttMs) : statusLabel(client),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: look.type.body.copyWith(fontSize: menuPx(context, 14), color: look.colors.inkSoft),
                        ),
                      ],
                    ),
            ),
            if (onTap != null) Icon(Icons.chevron_right, size: menuPx(context, 22), color: look.colors.ink),
          ],
        ),
      ),
    );
    return onTap == null ? row : GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: row);
  }
}

/// The controller mode: three segments, the one in use filled, and for Gyro and Sticks a Tune row under them. The mode
/// logic is the one place [canPickMode] and [pickPadMode] (bar_modes.dart).
class PartyModeSection extends ConsumerWidget {
  const PartyModeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final mode = ref.watch(gyroProvider.select((g) => g.mode));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: menuPx(context, 6), bottom: menuPx(context, 4)),
          child: Text(
            MapShopText.controllerMode,
            style: look.type.body.copyWith(fontSize: menuPx(context, 14), color: look.colors.inkSoft),
          ),
        ),
        SizedBox(
          key: const Key('partyMenuMode'),
          height: menuPx(context, menuButtonHeightPx),
          child: const MenuModeControl(keyPrefix: 'partyMenuMode'),
        ),
        if (mode != PadMode.dpad && mode != PadMode.halves) ...[
          SizedBox(height: menuPx(context, 6)),
          MenuButton(
            key: const Key('partyMenuTune'),
            label: mode == PadMode.gyro ? PhoneText.gyroSettings : PhoneText.stickSettings,
            hasChevron: true,
            onTap: () => mode == PadMode.gyro ? showGyroDialog(context) : showStickDialog(context),
          ),
        ],
      ],
    );
  }
}

/// A joined phone's way into Connect: the connection row's tap.
void openConnectFromMenu(BuildContext context, VoidCallback onClose) {
  onClose();
  openConnect(context);
}
