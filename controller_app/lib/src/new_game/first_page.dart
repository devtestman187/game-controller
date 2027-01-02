import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'game_door.dart';
import 'not_started_page.dart';

/// The new game's paper (PAPER in newgame/scripts/style.gd), which the launch picture and the cover have too.
const gamePaper = Color(0xFFFFF6E4);

/// Whether this phone opens the new game: an iPhone does, an iPad and Android do not yet.
final opensNewGameProvider = Provider<bool>((ref) => ref.watch(isIOSProvider) && !ref.watch(isTabletProvider));

/// The app's first page. An iPhone goes from it straight into the new game: bare paper, under which the engine starts,
/// with nothing of the old game built. Everywhere else, and when it is asked for, it is the old game.
class FirstPage extends ConsumerStatefulWidget {
  const FirstPage({super.key, required this.oldGame});

  /// The app as it was before the new game; built only when it is shown.
  final Widget oldGame;

  @override
  ConsumerState<FirstPage> createState() => _FirstPageState();
}

class _FirstPageState extends ConsumerState<FirstPage> {
  late DoorEnd _shown = ref.read(opensNewGameProvider) ? DoorEnd.newGame : DoorEnd.oldGame;

  @override
  void initState() {
    super.initState();
    if (_shown == DoorEnd.oldGame) {
      // The start-up asked which game this is before the app had a screen. Should it have been wrong, the old game
      // still gets its own crash answer here; otherwise this changes nothing.
      unawaited(ref.read(appLinkProvider).oldGame());
      return;
    }
    // After the first picture: the paper stands before the engine holds the app up.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_open()));
  }

  Future<void> _open() async {
    final end = await ref.read(gameDoorProvider).open();
    if (mounted) setState(() => _shown = end);
  }

  @override
  Widget build(BuildContext context) => switch (_shown) {
    DoorEnd.newGame => const ColoredBox(color: gamePaper, child: SizedBox.expand()),
    DoorEnd.oldGame => widget.oldGame,
    DoorEnd.notStarted => NotStartedPage(onOldGame: () => setState(() => _shown = DoorEnd.oldGame)),
    DoorEnd.neverDrew => const NotStartedPage(onOldGame: null),
  };
}
