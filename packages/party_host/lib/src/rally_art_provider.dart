/// The app-level switch for the Wind-Up Rally clay look (New look (test) switch).
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rally_game/rally_game.dart' show RallyClayScope;

import 'look_providers.dart' show lookSettingsProvider;

/// Tells the Rally board below it whether the clay look is on: it follows the New look switch alone (it watches only
/// [lookSettingsProvider] newLook).
class RallyClayScopeRoot extends ConsumerWidget {
  const RallyClayScopeRoot({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final switchOn = ref.watch(lookSettingsProvider.select((settings) => settings.newLook));
    return RallyClayScope(clay: switchOn, child: child);
  }
}
