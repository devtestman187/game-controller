import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../text/host_text.dart';
import '../text/night_text.dart';
import 'controller_menus.dart';
import 'host_button.dart';
import 'host_frame_screen.dart';
import 'night_footer_buttons.dart';
import 'night_game_rows.dart';
import 'scroll_more_hint.dart';

/// "Game settings": the night's game rows (the Wind-Up Rally's laps, steering help, drift, speed and car size when the
/// night plays it, then the easiest and hardest games) changed between two games, with a Back button. It is the TV's
/// way to what the phone's settings offer a hosting phone.
///
/// Every change goes through the settings' notifier, so it is saved as the night's default too, and the next round
/// reads the settings afresh, so a change lands at the next game; the game that just ended keeps what it had. City
/// Rush, the length, the games list, who picks and the Kids preset shape the night and are not here.
///
/// The players' pads drive other host screens, but not this one: the whole screen sits under [HostOnly], so a pad's
/// directions, A and B do nothing here. The remote, the keyboard and a touch work as on every host screen.
class NightGameSettingsScreen extends ConsumerWidget {
  const NightGameSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HostOnly(
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
        child: HostFrameScreen(
          title: NightText.gameSettings,
          body: ScrollMoreHint(
            child: ListView(
              key: const Key('nightGameSettingsList'),
              children: [
                const SizedBox(height: ToySizes.space8),
                ...NightGameRows.rows(ref, editWhileRunning: true),
                const SizedBox(height: ToySizes.space24),
              ],
            ),
          ),
          footer: [
            SizedBox(
              width: nightFooterButtonWidthFor(context, HostText.back),
              child: HostButton(
                key: const Key('nightGameSettingsBack'),
                label: HostText.back,
                icon: Icons.arrow_back,
                autofocus: true,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
