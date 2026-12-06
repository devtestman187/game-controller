import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/party_host.dart' show HostFrameInfo, PhoneText, ToyLookScope, ToySizes, askToEndNight;

import '../host/hosting.dart';
import '../providers.dart';
import 'bar_connection.dart' show ConnectionDot;
import 'bar_modes.dart';
import 'diagnostics_screen.dart';
import 'settings_screen.dart';

/// The menu card's width and the height of each row, in logical pixels: two columns of thumb-sized rows (maphome-mockups
/// P1m, 340 x 268).
const _cardWidthPx = 460.0;
const _rowHeightPx = 48.0;
const _tallRowHeightPx = 64.0;

/// [dp] device pixels in the host's frame, which draws at a scale (the menu is a thumb-sized target on the phone, so its
/// sizes are device pixels, not frame pixels).
double _px(BuildContext context, double dp) => dp / (HostFrameInfo.maybeOf(context)?.scale ?? 1);

const _endNight = 'End night';
const _modeLabel = 'Controller mode';

/// The host phone's menu behind the three dots on a map screen (maphome-mockups P1m), in place of the top bar: the pairing
/// code and address, the TV row, the controller mode, Settings, Diagnostics, End night and Stop hosting. A scrim dims the
/// map and the rail, and a tap on it calls [onClose]. Every row calls what the top bar calls today: Settings and
/// Diagnostics open their screens, End night asks first, as the scoreboard's Back does, and Stop hosting is the host chip's.
///
/// There is no Pause row: the bar's Start is not drawn at a City stop and a Start press there pauses nothing (A5a test).
class HostMenu extends ConsumerWidget {
  const HostMenu({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const Key('hostMenuScrim'),
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.4)),
          ),
        ),
        Center(
          child: DecoratedBox(
            key: const Key('hostMenu'),
            decoration: BoxDecoration(
              color: look.colors.paper,
              borderRadius: BorderRadius.circular(ToySizes.cardCorner),
              border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
            ),
            child: SizedBox(
              width: _px(context, _cardWidthPx),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [_CodeRow(), _TvRow(), _ModeRow()],
                      ),
                    ),
                    const SizedBox(width: ToySizes.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Row(
                            rowKey: 'hostMenuSettings',
                            label: PhoneText.settings,
                            onTap: () {
                              onClose();
                              Navigator.of(context)
                                  .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
                            },
                          ),
                          _Row(
                            rowKey: 'hostMenuDiagnostics',
                            label: PhoneText.diagnostics,
                            onTap: () {
                              onClose();
                              Navigator.of(context)
                                  .push(MaterialPageRoute<void>(builder: (_) => const DiagnosticsScreen()));
                            },
                          ),
                          // Asks first; a No leaves the menu up.
                          _Row(rowKey: 'hostMenuEndNight', label: _endNight, onTap: () => askToEndNight(context, ref)),
                          _Row(
                            rowKey: 'hostMenuStopHosting',
                            label: PhoneText.stopHosting,
                            color: look.colors.bad,
                            onTap: () => ref.read(hostingProvider.notifier).stop(),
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
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.rowKey, required this.label, required this.onTap, this.color});

  final String rowKey;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return InkWell(
      key: Key(rowKey),
      onTap: onTap,
      child: SizedBox(
        height: _px(context, _rowHeightPx),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(label, style: look.type.button.copyWith(color: color ?? look.colors.ink)),
        ),
      ),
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
      return SizedBox(key: const Key('hostMenuCode'), height: _px(context, _tallRowHeightPx));
    }
    final state = ref.watch(party.hostStateProvider);
    final address = state.addresses.firstOrNull?.address;
    return ConstrainedBox(
      key: const Key('hostMenuCode'),
      constraints: BoxConstraints(minHeight: _px(context, _tallRowHeightPx)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(state.host.pairingCode, style: look.type.title.copyWith(color: look.colors.ink)),
          if (address != null)
            Text(
              address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: look.type.body.copyWith(color: look.colors.inkSoft),
            ),
        ],
      ),
    );
  }
}

/// The TV row: the link's dot, the host's name and whether it is connected.
class _TvRow extends ConsumerWidget {
  const _TvRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final client = ref.watch(clientStateProvider);
    return SizedBox(
      key: const Key('hostMenuTv'),
      height: _px(context, _rowHeightPx),
      child: Row(
        children: [
          const ConnectionDot(),
          const SizedBox(width: ToySizes.space8),
          Expanded(
            child: Text(
              client.isConnected ? client.hostLabel : PhoneText.status(client.status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: look.type.button.copyWith(color: look.colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// The controller mode: the same three labels the top bar changes it with.
class _ModeRow extends StatelessWidget {
  const _ModeRow();

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return ConstrainedBox(
      key: const Key('hostMenuMode'),
      constraints: BoxConstraints(minHeight: _px(context, _tallRowHeightPx)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_modeLabel, style: look.type.body.copyWith(color: look.colors.inkSoft)),
          const FittedBox(alignment: Alignment.centerLeft, fit: BoxFit.scaleDown, child: BarModes()),
        ],
      ),
    );
  }
}
