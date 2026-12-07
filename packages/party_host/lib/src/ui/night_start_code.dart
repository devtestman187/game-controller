import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../providers.dart';
import '../text/host_text.dart';

/// The pairing code in the night's start card header (topbar1, picture S1): the paper pill the join screen's header has
/// ([JoinScreen]'s code chip), with the word and the four figures, so a player at the table can read what to type
/// before the night starts. It only says the code: a tap does nothing and it takes no focus. It follows the host's
/// state, so a new code from the menu shows at once.
class NightStartCode extends ConsumerWidget {
  const NightStartCode({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final code = ref.watch(hostStateProvider.select((s) => s.host.pairingCode));
    return ToyCard(
      key: const Key('nightStartCode'),
      padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(HostText.code, style: look.type.body.copyWith(color: look.colors.inkSoft)),
          const SizedBox(width: ToySizes.space8),
          Text(
            code,
            style: look.type.button.copyWith(
              color: look.colors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// The header's right end on the start card: the code pill, then [lengthChips] (the rounds chips, or the City Rush
/// line), so the chips stay next to the phone's floating buttons and the code stands left of them.
class NightStartHeaderTrailing extends StatelessWidget {
  const NightStartHeaderTrailing({super.key, required this.lengthChips});

  final Widget lengthChips;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const NightStartCode(),
      const SizedBox(width: ToySizes.space16),
      lengthChips,
    ],
  );
}
