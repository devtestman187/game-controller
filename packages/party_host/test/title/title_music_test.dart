import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import '../support/host_harness.dart';
import '../support/toy_fonts.dart';

/// The title plays the lobby's loop (polish A4): it starts once with the title, the lobby that replaces it carries on
/// the same loop with no stop and start, and Music at 0 plays nothing.

/// A title with a button that replaces it with the game picker, as the home does when Play is tapped.
class _TitleThenLobby extends StatelessWidget {
  const _TitleThenLobby();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const TitleScene(stage: TitleStage.home),
      Center(
        child: ElevatedButton(
          key: const Key('toLobby'),
          onPressed: () =>
              Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const GamesScreen())),
          child: const Text('go'),
        ),
      ),
    ],
  );
}

void main() {
  setUpAll(loadLookFonts);

  testWidgets('the title starts the lobby loop once', (tester) async {
    await pumpHost(tester, screen: const TitleScene(stage: TitleStage.intro), stillSky: false);
    await tester.pump(const Duration(seconds: 1));
    expect(sounds.loop, 'lobby');
    expect(sounds.loopStarts, ['lobby']);
  });

  testWidgets('title to lobby gives no stop and no restart', (tester) async {
    await pumpHost(tester, screen: const _TitleThenLobby(), stillSky: false);
    await tester.pump(const Duration(seconds: 1));
    expect(sounds.loopStarts, ['lobby']);
    expect(sounds.loopStops, isEmpty);

    await tester.tap(find.byKey(const Key('toLobby')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GamesScreen), findsOneWidget);
    expect(find.byType(TitleScene), findsNothing);
    expect(sounds.loop, 'lobby');
    expect(sounds.loopStarts, ['lobby'], reason: 'the lobby carries on the title\'s loop');
    expect(sounds.loopStops, isEmpty, reason: 'no stop between the title and the lobby');
  });

  testWidgets('Music at 0 plays no loop on the title', (tester) async {
    await pumpHost(tester, screen: const TitleScene(stage: TitleStage.intro), stillSky: false);
    final container = ProviderScope.containerOf(tester.element(find.byType(TitleScene)));
    container.read(soundSettingsProvider.notifier).setMusicVolume(0);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sounds.loop, isNull);
  });
}
