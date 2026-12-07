import 'package:controller/src/ui/bar_connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show PhoneText, ToyBadge, ToyCharacter, toyAccessoryHeadroom;

import 'support/pump_app.dart';

/// The most height the badge's disc and its accessory headroom may take: 48 px, what the old bar's row gave it.
const _badgeCeilingPx = 48.0;

void main() {
  group('the bar\'s badge (M13 step 8, rule 7)', () {
    testWidgets('it is the look\'s badge wearing P3\'s character, at the disc\'s own height', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected.copyWith(player: 3));
      await settle(tester);
      final badge = tester.widget<ToyBadge>(find.byType(ToyBadge));
      expect(badge.number, 3);
      expect(badge.character, ToyCharacter.forPlayer(3), reason: 'it wears P3\'s accessory');
      expect(badge.diameter, playerBadgeDiameter);
      final box = tester.getSize(find.byKey(const Key('playerBadge')));
      expect(box.height, closeTo(playerBadgeDiameter + toyAccessoryHeadroom(playerBadgeDiameter), 0.01));
      expect(box.height, lessThanOrEqualTo(_badgeCeilingPx), reason: 'the disc and its headroom fit 48 px');
    });

    testWidgets('its tooltip still says whose it is', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected.copyWith(player: 2));
      await settle(tester);
      expect(find.byTooltip(PhoneText.youArePlayer(2)), findsOneWidget);
      expect(tester.widget<ToyBadge>(find.byType(ToyBadge)).character, ToyCharacter.forPlayer(2));
    });

    testWidgets('no player, no badge', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected);
      await settle(tester);
      expect(find.byKey(const Key('playerBadge')), findsNothing);
      expect(find.byType(ToyBadge), findsNothing);
    });
  });
}
