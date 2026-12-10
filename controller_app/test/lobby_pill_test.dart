import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

Finder _k(String key) => find.byKey(Key(key));

/// Polish A3: the hosting phone's lobby shows the player once, as the chip beside the join code, so the top-middle status
/// pill (badge) is not drawn there. It stays on the host's other screens and on a joined phone's screens.
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  testWidgets('the hosting phone\'s lobby has no status pill, and the menu dots stay', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester, gameList: false);
    expect(_k('nightLobby'), findsOneWidget, reason: 'the host phone is on the lobby');
    expect(_k('statusPill'), findsNothing, reason: 'the chip beside the code shows the same player');
    expect(_k('floatingDots'), findsOneWidget);
    await tester.runAsync(host.dispose);
  });

  testWidgets('the hosting phone\'s other screens still show the status pill', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    // The lobby stays mounted under the game list, but it is not the screen any more.
    expect(_k('statusPill'), findsOneWidget);
    await tester.runAsync(host.dispose);
  });

  testWidgets('a joined phone shows the status pill', (tester) async {
    final app = await pumpApp(tester, paired: true);
    app.client.emit(connected.copyWith(player: 1));
    await settle(tester);
    expect(_k('statusPill'), findsOneWidget);
  });
}
