import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/gate_banner.dart';

import 'support/all_looks.dart';

/// The picker's colour the dot test passes, any opaque colour.
const _dot = Color(0xFF2E9BF0);

/// A banner width, in logical px, narrow enough that the long headline wraps to two rows.
const _narrowWidthPx = 400.0;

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

  testWidgets('a set maxWhyLines cuts the headline to one row too, so the banner is shorter, in every look', (
    tester,
  ) async {
    const headline = 'Mia picks who gets the gate and so on and on and on and on and on';
    Future<double> bannerHeight(HostLook look, int? maxWhyLines) async {
      await pumpHostLook(
        tester,
        look,
        screen: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: _narrowWidthPx,
            child: GateBanner(
              key: const Key('banner'),
              headline: headline,
              why: 'Mia won game 3.',
              dotColor: _dot,
              maxWhyLines: maxWhyLines,
            ),
          ),
        ),
      );
      return tester.getSize(find.byKey(const Key('banner'))).height;
    }

    await forEachLook(tester, (look) async {
      final free = await bannerHeight(look, null);
      final cut = await bannerHeight(look, 1);
      expect(tester.widget<Text>(find.text(headline)).maxLines, 1, reason: '$look one headline row');
      expect(cut, lessThan(free), reason: '$look cut=$cut free=$free');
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
