import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/host_app.dart';
import 'support/host_stop.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The joined phone of joinPhone measures its quiet time on the real clock, while the test pumps a fake one. A
/// loaded machine can pass seconds of real time between two pumps with no socket event handled; the phone must not
/// call that a lost connection (its close would leave a 5 s socket timer pending on the fake clock).
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);
  setUp(() => HttpOverrides.global = null);

  testWidgets('a joined phone survives seconds of real time between pumps', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester, gameList: false);
    final phone = await joinPhone(tester, host, 'phone-2');
    sleep(const Duration(seconds: 3)); // a stalled test isolate: real time passes, no real I/O is handled
    await settle(tester);
    expect(phone.snapshot.isConnected, isTrue, reason: 'the phone did not drop the link');
    await tester.runAsync(phone.dispose);
    await tester.runAsync(host.dispose);
  });
}
