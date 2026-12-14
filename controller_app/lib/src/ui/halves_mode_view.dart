import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show toyLookProvider;

import '../providers.dart';

/// Halves mode, for a game that steers with one thumb (the wind-up rally): the left thumb's area, which [PadModeView] gives
/// it, is two big buttons side by side. The left half sends D-pad left (dpadX -1), the right half sends right (+1), and a
/// lifted finger sends 0. Each finger is followed from touch-down, so a thumb can slide from one half to the other without
/// lifting, and with two fingers down the newest one wins (the tracker's D-pad rule).
///
/// With [only] set, this is just that one half, filling its box: the host phone's landscape race puts the two halves at the
/// two edges of the screen, each its own [HalvesModeView].
class HalvesModeView extends ConsumerWidget {
  const HalvesModeView({super.key, this.only});

  /// -1 for just the left half, 1 for just the right half, null for both side by side.
  final int? only;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final input = ref.watch(padProvider);
    final pad = ref.read(padProvider.notifier);
    final look = ref.watch(toyLookProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        Widget half(String side, int dx, IconData icon) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: DecoratedBox(
              key: Key('halves$side'),
              decoration: BoxDecoration(
                color: input.dx == dx ? look.colors.caution : look.colors.paper,
                border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(child: Icon(icon, size: 48, color: look.colors.ink)),
            ),
          ),
        );
        final left = only == null || only == -1;
        final right = only == null || only == 1;
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => pad.dpad(e.pointer, _direction(e.localPosition, width)),
          onPointerMove: (e) => pad.dpad(e.pointer, _direction(e.localPosition, width)),
          onPointerUp: (e) => pad.up(e.pointer),
          onPointerCancel: (e) => pad.up(e.pointer),
          child: Row(
            children: [
              if (left) half('Left', -1, Icons.arrow_back_rounded),
              if (right) half('Right', 1, Icons.arrow_forward_rounded),
            ],
          ),
        );
      },
    );
  }

  /// Alone, the half's own way. Both: left of the middle is -1; the middle and right of it +1.
  (int, int) _direction(Offset local, double width) => (only ?? (local.dx < width / 2 ? -1 : 1), 0);
}
