import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/gate_banner.dart';

import 'support/all_looks.dart';

/// The picker's colour the dot test passes, any opaque colour.
const _dot = Color(0xFF2E9BF0);

void main() {
  testWidgets('the banner shows the headline, the why line and the dot while picking, in every look', (tester) async {
    await forEachLook(tester, (look) async {
      await pumpHostLook(
        tester,
        look,
        screen: const GateBanner(headline: 'Mia picks!', why: 'Mia won game 3.', dotColor: _dot),
      );
      expect(find.text('Mia picks!'), findsOneWidget, reason: '$look headline');
      expect(find.text('Mia won game 3.'), findsOneWidget);
      expect(find.byKey(const Key('gateBannerDot')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the banner without a why or dot shows only the headline, in every look', (tester) async {
    await forEachLook(tester, (look) async {
      await pumpHostLook(tester, look, screen: const GateBanner(headline: 'Gate on Kim\'s road'));
      expect(find.text('Gate on Kim\'s road'), findsOneWidget, reason: '$look headline');
      expect(find.byKey(const Key('gateBannerDot')), findsNothing);
    });
  });
}
