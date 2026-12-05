import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../opening_seen_setting.dart';
import '../text/night_setup_text.dart';
import 'host_focus_ring.dart';

/// The night setup's "Show the intro" switch: on, the next City Rush night plays the long opening even if this device
/// has seen it. A setting of this device, so it stays editable while a night is under way.
class ShowIntroRow extends ConsumerWidget {
  const ShowIntroRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HostFocusRing(
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          key: const Key('nightShowIntro'),
          contentPadding: EdgeInsets.zero,
          title: const Text(NightSetupText.showIntro),
          subtitle: const Text(NightSetupText.showIntroLine),
          value: ref.watch(showIntroProvider),
          onChanged: ref.read(showIntroProvider.notifier).set,
        ),
      ),
    );
  }
}
