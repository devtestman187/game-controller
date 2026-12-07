import 'package:controller/src/host/hosting.dart';
import 'package:controller/src/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_app.dart';

/// opening1b B2: the joined phone lists `opening` and `city`; the host phone's own player does not (the host draws
/// its own opening and city, so the server must not send them).
void main() {
  test('the joined phone lists opening and city after choices', () async {
    SharedPreferences.setMockInitialValues({});
    final identity = loadIdentity(await SharedPreferences.getInstance());
    expect(identity.capabilities, containsAll([Capability.opening, Capability.city]));
    expect(identity.toHello().capabilities, containsAll([Capability.opening, Capability.city]));
  });

  test('the host phone\'s own player lists neither, and keeps the rest it kept before', () async {
    SharedPreferences.setMockInitialValues({});
    final identity = loadIdentity(await SharedPreferences.getInstance());
    final own = ownPlayerIdentity(identity);
    expect(own.capabilities, isNot(contains(Capability.opening)));
    expect(own.capabilities, isNot(contains(Capability.city)));
    expect(own.capabilities, [Capability.metrics, Capability.rating, Capability.layout, Capability.status]);
    expect(own.controllerId, identity.controllerId);
  });

  testWidgets('OB11 (what exists today): the menu\'s mode rows change the controller mode', (tester) async {
    final app = await pumpApp(tester, paired: true);
    app.client.emit(connected);
    await tester.pump();
    expect(find.byKey(const Key('leftStick')), findsNothing, reason: 'the D-pad is the mode a phone starts in');
    await tester.tap(find.byKey(const Key('floatingDots')));
    await tester.pump(const Duration(milliseconds: 500));
    // The menu stays open after a pick, so the second pick needs no second tap on the dots.
    await tester.tap(find.byKey(const Key('partyMenuMode-sticks')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('leftStick')), findsOneWidget);
    await tester.tap(find.byKey(const Key('partyMenuMode-dpad')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('leftStick')), findsNothing, reason: 'back to the D-pad');
  });
}
