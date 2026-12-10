import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/testing.dart' as party_test;

import 'support/pump_app.dart';

/// A joined phone's launch splash plays no lobby music (polish B3): the title scene wraps itself in the lobby hold,
/// and the splash, which waits for the reconnect, must not. Home's own title still plays the loop.
void main() {
  final title = find.byType(party.TitleScene);

  testWidgets('a paired phone\'s splash plays no lobby loop while it waits for the reconnect', (tester) async {
    final sounds = party_test.FakeSoundPlayer();
    await pumpApp(
      tester,
      paired: true,
      reconnectWait: const Duration(seconds: 3),
      launchTitle: const Duration(milliseconds: 800),
      extra: [party.soundPlayerProvider.overrideWithValue(sounds)],
    );
    // pumpApp spent 0.5 s; run on well past the 0.8 s minimum, still inside the 3 s wait.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(title, findsOneWidget, reason: 'the splash is still up, waiting for the reconnect');
    expect(sounds.loop, isNull);
    expect(sounds.loopStarts, isEmpty, reason: 'a joined phone never plays the lobby loop');

    // Let the reconnect wait end so no timer is left pending.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Home\'s title still starts the lobby loop', (tester) async {
    final sounds = party_test.FakeSoundPlayer();
    await pumpApp(tester, toConnect: false, extra: [party.soundPlayerProvider.overrideWithValue(sounds)]);
    await tester.pump(const Duration(seconds: 1));
    expect(title, findsOneWidget);
    expect(sounds.loopStarts, ['lobby']);
  });
}
