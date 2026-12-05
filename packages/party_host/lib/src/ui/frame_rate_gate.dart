import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/art/city_frame_hook.dart';
import '../frame_rate_setting.dart';

/// Puts the frame-time readout over [child] while the setting is on, else leaves [child] as it is. The hook's
/// stack loosens its constraints, so the child is given the whole room back.
class FrameRateGate extends ConsumerWidget {
  /// Creates the gate around [child].
  const FrameRateGate({required this.child, super.key});

  /// What the readout sits over.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(showFrameRateProvider)) return child;
    return CityFrameHook(
      key: const Key('frameRate'),
      child: SizedBox.expand(child: child),
    );
  }
}
