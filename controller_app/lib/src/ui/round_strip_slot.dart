import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gyro.dart';
import '../pill_layout.dart';
import '../providers.dart';
import 'status_pill.dart';

/// Where the joined phone's round strip stands (topbar1 pill slice, P1j): at the left edge, 12 in, up to 300 wide, and
/// ending 8 before the status pill, which stays at the center. The strip is the flexible part: a badge alone leaves it
/// its 300, the widest status leaves it at least what its round and clock need. It fills its parent, the screen, and
/// takes touches only where the strip is drawn.
class RoundStripSlot extends ConsumerWidget {
  const RoundStripSlot({super.key, required this.child});

  /// The strip itself.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parts = ref.watch(pillPartsProvider);
    final mode = ref.watch(gyroProvider.select((g) => g.mode));
    final mm = ref.watch(pxPerMmProvider);
    final buttonSize = ref.watch(stickSettingsProvider.select((s) => s.buttonSize));
    return LayoutBuilder(
      builder: (context, box) {
        final pill = parts.status != null
            ? pillMaxWidth(box.biggest, mode: mode, mm: mm, buttonSize: buttonSize)
            : parts.player != null
            ? pillBadgeOnlyPx
            : 0.0;
        return Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: stripLeftPx),
            child: SizedBox(
              width: stripWidth(box.biggest, pillWidth: pill),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
