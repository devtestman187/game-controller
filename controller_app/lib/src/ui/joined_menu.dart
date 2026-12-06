import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show PhoneText, ToyLook, ToyLookScope, ToySizes;
import 'package:protocol/protocol.dart' show GameLayoutMessage;

import '../gyro.dart';
import '../providers.dart';
import 'bar_connection.dart' show ConnectionDot;
import 'connect_screen.dart' show openConnect;
import 'labels.dart';
import 'map_shop_text.dart';
import 'settings_screen.dart';

/// The menu card's width, in logical pixels, and the room the rail's top row takes above it (8 + 56 + 8).
const _menuWidthPx = 264.0;
const _menuTopPx = 72.0;

/// The height of the menu's rows: each is a thumb-sized target.
const _rowHeightPx = 56.0;
const _modeHeightPx = 48.0;

/// The joined phone's menu behind the three dots (joined-mockups A6d): the TV connection row, the controller mode and
/// Settings. A scrim dims the map and the rail; a tap on it closes the menu. [railRight] is the rail's distance from the
/// right edge, so the card lines up under the dots.
class JoinedMenu extends ConsumerWidget {
  const JoinedMenu({super.key, required this.railRight, required this.onClose});

  final double railRight;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final client = ref.watch(clientStateProvider);
    final gyro = ref.watch(gyroProvider);
    final game = ref.watch(gameLayoutProvider);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const Key('joinedMenuScrim'),
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.4)),
          ),
        ),
        Positioned(
          top: _menuTopPx,
          right: railRight,
          child: DecoratedBox(
            key: const Key('joinedMenu'),
            decoration: BoxDecoration(
              color: look.colors.paper,
              borderRadius: BorderRadius.circular(ToySizes.cardCorner),
              border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
            ),
            child: SizedBox(
              width: _menuWidthPx,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TvRow(
                      name: client.isConnected ? client.hostLabel : PhoneText.status(client.status),
                      status: client.isConnected ? MapShopText.connected : statusLabel(client),
                      onTap: () {
                        onClose();
                        openConnect(context);
                      },
                    ),
                    Divider(color: look.colors.inkSoft, height: ToySizes.space4),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: ToySizes.space4),
                      child: Text(
                        MapShopText.controllerMode,
                        style: look.type.body.copyWith(color: look.colors.inkSoft),
                      ),
                    ),
                    Row(
                      children: [
                        for (final mode in PadMode.values)
                          Expanded(
                            child: _ModeButton(
                              mode: mode,
                              isSelected: gyro.mode == mode,
                              isEnabled: _canPick(mode, game, gyro),
                              onTap: () => _pick(context, ref, mode),
                            ),
                          ),
                      ],
                    ),
                    Divider(color: look.colors.inkSoft, height: ToySizes.space12),
                    InkWell(
                      key: const Key('menuSettings'),
                      onTap: () {
                        onClose();
                        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
                      },
                      child: SizedBox(
                        height: _modeHeightPx,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                MapShopText.settings,
                                style: look.type.button.copyWith(color: look.colors.ink),
                              ),
                            ),
                            Icon(Icons.chevron_right, color: look.colors.ink),
                          ],
                        ),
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

  /// Whether the pad can switch to [mode] now, as the bar decides it: the game allows it, and gyro needs a gyro.
  static bool _canPick(PadMode mode, GameLayoutMessage game, GyroState gyro) => switch (mode) {
    PadMode.dpad || PadMode.sticks => game.allows(mode.name),
    PadMode.gyro =>
      game.allows(mode.name) &&
          gyro.availability != GyroAvailability.unavailable &&
          gyro.availability != GyroAvailability.checking,
  };

  /// Switches the pad, or says why it cannot, as the bar's labels do.
  static Future<void> _pick(BuildContext context, WidgetRef ref, PadMode mode) async {
    final ok = await ref.read(gyroProvider.notifier).setMode(mode);
    if (!ok && context.mounted) {
      final problem = ref.read(gyroProvider).problem ?? PhoneText.gyroUnavailable;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
    }
  }
}

class _TvRow extends StatelessWidget {
  const _TvRow({required this.name, required this.status, required this.onTap});

  final String name;
  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return InkWell(
      key: const Key('menuTv'),
      onTap: onTap,
      child: SizedBox(
        height: _rowHeightPx,
        child: Row(
          children: [
            const ConnectionDot(),
            const SizedBox(width: ToySizes.space12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: look.type.button.copyWith(color: look.colors.ink),
                  ),
                  Text(status, style: look.type.body.copyWith(color: look.colors.inkSoft)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({required this.mode, required this.isSelected, required this.isEnabled, required this.onTap});

  final PadMode mode;
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ToyLook look = ToyLookScope.of(context);
    return Opacity(
      opacity: isEnabled ? 1 : 0.45,
      child: GestureDetector(
        key: Key('menuMode-${mode.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: isEnabled ? onTap : null,
        child: Semantics(
          button: true,
          selected: isSelected,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isSelected ? look.colors.caution : look.colors.paper,
              border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
            ),
            child: SizedBox(
              height: _modeHeightPx,
              child: Center(
                child: Text(
                  PhoneText.modeName(mode.name),
                  style: look.type.button.copyWith(color: look.colors.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
