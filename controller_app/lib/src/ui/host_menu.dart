import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/party_host.dart' show PhoneText, ToyLookScope, ToySizes, askToEndNight;

import '../host/hosting.dart';
import '../providers.dart';
import 'bar_connection.dart' show ConnectionDot;
import 'diagnostics_screen.dart';
import 'host_menu_parts.dart';
import 'labels.dart';
import 'settings_screen.dart';

/// The card's width in device pixels (maphome-mockups P1m: 340 wide, about 268 tall).
const _cardWidthPx = 340.0;

/// Where the card stands, in frame pixels: its top is the rail's top row (8 + 56) and a gap under it; the dots button is
/// half the rail's 104 minus its 2 gap wide, so its middle is 25.5 in from the rail's right edge.
const _cardTopPx = 72.0;
const _dotsMiddlePx = 25.5;

const _endNight = 'End night';
const _modeLabel = 'Controller mode';
const _codeLabel = 'Code';
const _connected = 'Connected';

/// The host phone's menu behind the three dots on a map screen (maphome-mockups P1m), in place of the top bar: a card
/// under the dots button with a small pointer up to it, the map showing round it. The left column has the pairing code and
/// address, the TV row with its status, the controller mode and Stop hosting (red); the right column has Settings,
/// Diagnostics and End night. A tap anywhere else calls [onClose]. [railRight] is the rail's distance from the right edge,
/// so the card lines up under the dots. Every row calls what the top bar calls today: Settings and Diagnostics open their
/// screens, End night asks first, as the scoreboard's Back does, and Stop hosting is the host chip's.
///
/// There is no Pause row: the bar's Start is not drawn at a City stop and a Start press there pauses nothing (A5a test,
/// "at a City stop the phone's Start does nothing").
class HostMenu extends ConsumerWidget {
  const HostMenu({super.key, required this.onClose, this.railRight = 8});

  final VoidCallback onClose;
  final double railRight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(key: const Key('hostMenuScrim'), behavior: HitTestBehavior.opaque, onTap: onClose),
        ),
        Positioned(
          top: _cardTopPx,
          right: railRight,
          child: DecoratedBox(
            key: const Key('hostMenu'),
            decoration: BoxDecoration(
              color: look.colors.paper,
              borderRadius: BorderRadius.circular(ToySizes.cardCorner),
              border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
            ),
            child: SizedBox(
              width: menuPx(context, _cardWidthPx),
              child: Padding(
                padding: EdgeInsets.all(menuPx(context, 10)),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Expanded(child: _LeftColumn()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: menuPx(context, 8)),
                        child: VerticalDivider(width: 1, thickness: 1, color: look.colors.inkSoft),
                      ),
                      SizedBox(
                        width: menuPx(context, 142),
                        child: Column(
                          children: [
                            MenuButton(
                              key: const Key('hostMenuSettings'),
                              label: PhoneText.settings,
                              hasChevron: true,
                              onTap: () {
                                onClose();
                                Navigator.of(context)
                                    .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
                              },
                            ),
                            MenuButton(
                              key: const Key('hostMenuDiagnostics'),
                              label: PhoneText.diagnostics,
                              hasChevron: true,
                              onTap: () {
                                onClose();
                                Navigator.of(context)
                                    .push(MaterialPageRoute<void>(builder: (_) => const DiagnosticsScreen()));
                              },
                            ),
                            // Asks first; a No leaves the menu up.
                            MenuButton(
                              key: const Key('hostMenuEndNight'),
                              label: _endNight,
                              onTap: () => askToEndNight(context, ref),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: _cardTopPx - menuPx(context, 9),
          right: railRight + _dotsMiddlePx - menuPx(context, 9),
          child: const IgnorePointer(child: MenuPointer(key: Key('hostMenuPointer'))),
        ),
      ],
    );
  }
}

class _LeftColumn extends ConsumerWidget {
  const _LeftColumn();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CodeRow(),
        const _TvRow(),
        Padding(
          padding: EdgeInsets.only(top: menuPx(context, 6), bottom: menuPx(context, 4)),
          child: Text(
            _modeLabel,
            style: look.type.body.copyWith(fontSize: menuPx(context, 14), color: look.colors.inkSoft),
          ),
        ),
        const KeyedSubtree(key: Key('hostMenuMode'), child: MenuModeControl()),
        SizedBox(height: menuPx(context, 8)),
        MenuRedButton(
          key: const Key('hostMenuStopHosting'),
          label: PhoneText.stopHosting,
          onTap: () => ref.read(hostingProvider.notifier).stop(),
        ),
      ],
    );
  }
}

/// The pairing code and the address to type in, as the host chip's menu shows them.
class _CodeRow extends ConsumerWidget {
  const _CodeRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final host = ref.watch(hostingProvider);
    if (host == null || !host.live) {
      return SizedBox(key: const Key('hostMenuCode'), height: menuPx(context, 52));
    }
    final state = ref.watch(party.hostStateProvider);
    final address = state.addresses.firstOrNull?.address;
    return SizedBox(
      key: const Key('hostMenuCode'),
      height: menuPx(context, 52),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$_codeLabel ${state.host.pairingCode}',
            style: look.type.title.copyWith(fontSize: menuPx(context, 21), color: look.colors.ink),
          ),
          if (address != null)
            Text(
              address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: look.type.body.copyWith(fontSize: menuPx(context, 14), color: look.colors.inkSoft),
            ),
        ],
      ),
    );
  }
}

/// The TV row: the link's dot, the host's name and under it whether it is connected.
class _TvRow extends ConsumerWidget {
  const _TvRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final client = ref.watch(clientStateProvider);
    return SizedBox(
      key: const Key('hostMenuTv'),
      height: menuPx(context, 52),
      child: Row(
        children: [
          const ConnectionDot(),
          const SizedBox(width: ToySizes.space8),
          Expanded(
            child: Column(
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
                  client.isConnected ? _connected : statusLabel(client),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: look.type.body.copyWith(fontSize: menuPx(context, 14), color: look.colors.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
