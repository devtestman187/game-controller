import 'package:controller/src/host/host_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

void main() {
  setUpAll(loadPuzzles);
  setUpAll(loadHostFonts);

  group('Home to host (start sequence slice 5)', () {
    testWidgets('launching the host opens its route as the wipe, not the fade', (tester) async {
      await pumpHostApp(tester);
      await tester.tap(find.byKey(const Key('hostGame')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('hostOnDevice')));
      await settle(tester);
      await untilShown(tester, find.byType(HostScreen), 'The host route');

      final route = ModalRoute.of(tester.element(find.byType(HostScreen)));
      expect(route, isA<party.ToyWipeRoute<void>>(), reason: 'Home to host uses the wipe route');

      // Answer the consent prompt that comes over the first frame, then let
      // the host finish starting and dispose it (its server binds outside the clock).
      await tester.tap(find.byKey(const Key('consentNo')));
      await settle(tester);
      final host = hostOf(tester);
      await until(tester, () => host.started, () => 'The host did not start');
      await tester.runAsync(host.dispose);
    });
  });
}
