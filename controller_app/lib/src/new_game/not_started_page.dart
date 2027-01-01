import 'package:flutter/material.dart';
import 'package:party_host/party_host.dart' show ToyButton, ToyLook, ToyLookScope, ToyPalette, ToySizes, toyTheme;

import 'first_page.dart';

/// Shown in place of the new game when its engine did not start: what to do, and the way to the old game. It brings its
/// own look, always the light one, as nothing of the old game runs around it.
class NotStartedPage extends StatelessWidget {
  const NotStartedPage({super.key, required this.onOldGame});

  static const title = 'The game did not start.';
  static const advice = 'Close the app and open it again.';
  static const oldGame = 'Old game';

  /// The advice's size in logical px: the one thing to do stands well over the phone's floor of 14.
  static const _advicePx = 22.0;

  /// Null while the engine runs hidden behind the page: there is no button then.
  final VoidCallback? onOldGame;

  @override
  Widget build(BuildContext context) {
    final onOldGame = this.onOldGame;
    final look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
    final ink = look.colors.ink;
    return ToyLookScope(
      look: look,
      child: MaterialApp(
        title: 'Thumb Party',
        debugShowCheckedModeBanner: false,
        theme: toyTheme(look),
        home: Scaffold(
          backgroundColor: gamePaper,
          body: SafeArea(
            minimum: const EdgeInsets.symmetric(horizontal: ToySizes.space16),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: ToySizes.space16,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: look.type.title.copyWith(color: ink),
                  ),
                  Text(
                    advice,
                    textAlign: TextAlign.center,
                    style: look.type.body.copyWith(color: ink, fontSize: _advicePx),
                  ),
                  if (onOldGame != null) ToyButton(label: oldGame, color: look.colors.paper, onPressed: onOldGame),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
