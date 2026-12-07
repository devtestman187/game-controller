import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1: with no bar the host frame takes the whole 852x393 window (scale
/// 0.72778, up from 0.63148 under the 52 px bar), so the join screen's footer
/// must still lie inside the window once the route has landed. The join route
/// slides in from the right: a tap made while it slides lands outside the
/// window, which is why a test settles before it taps Start.
void main() {
  setUpAll(loadPuzzles);
  setUpAll(loadHostFonts);

  testWidgets('the join screen\'s Start and Back lie inside the 852x393 window once the route has landed', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await untilShown(tester, find.byKey(const Key('random-easy')), 'The puzzle list');
    await tester.tap(find.byKey(const Key('random-easy')));
    await untilShown(tester, find.byType(party.JoinScreen), 'The join screen');
    await settle(tester);

    const window = Rect.fromLTWH(0, 0, 852, 393);
    for (final key in ['joinStart', 'joinBack']) {
      final rect = tester.getRect(find.byKey(Key(key)));
      expect(window.contains(rect.topLeft) && window.contains(rect.bottomRight), isTrue, reason: '$key at $rect');
    }
    await tester.runAsync(host.dispose);
  });
}
