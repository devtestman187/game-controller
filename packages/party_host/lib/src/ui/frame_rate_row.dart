import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../frame_rate_setting.dart';
import '../text/settings_text.dart';
import 'host_focus_ring.dart';

/// The Look and sound switch for the City map's frame-time readout. Like the effects switch, it has a Material of
/// its own to paint on and a focus ring for the remote.
class FrameRateRow extends ConsumerWidget {
  const FrameRateRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HostFocusRing(
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          key: const Key('lookFrameRate'),
          contentPadding: EdgeInsets.zero,
          title: const Text(SettingsText.showFrameTimes),
          subtitle: const Text(SettingsText.showFrameTimesLine),
          value: ref.watch(showFrameRateProvider),
          onChanged: ref.read(showFrameRateProvider.notifier).set,
        ),
      ),
    );
  }
}
