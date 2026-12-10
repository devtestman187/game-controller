import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/readability_scenes.dart';
import '../support/toy_fonts.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// Owner's Q2 answer (Dec 10, "Drop extra lines"): on an 8-seat reveal and final screen at 667 px wide or less, the
/// gate sentence and the "Closest to the Plaza, most Bolts" subtitle are hidden. A wider phone keeps both.
const _gateSentence = 'put a gate on';
const _crownSubtitle = 'Closest to the Plaza, most Bolts';

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final (device, narrow) in [(const Size(640, 360), true), (const Size(844, 390), false)]) {
    final label = '${device.width.toInt()}x${device.height.toInt()}';

    systestWidgets('reveal-8 at $label: the gate sentence is ${narrow ? 'hidden' : 'shown'}', (tester) async {
      final finish = await mountReadabilityScene('reveal-gate-closed-8', tester, device);
      await tester.pump();
      expect(find.textContaining(_gateSentence), narrow ? findsNothing : findsOneWidget);
      expect(find.byKey(const Key('mapHomeGateLine')), narrow ? findsNothing : findsOneWidget);
      await finish();
      tester.takeException();
    });

    systestWidgets('final-8 at $label: the crown subtitle is ${narrow ? 'hidden' : 'shown'}', (tester) async {
      final finish = await mountReadabilityScene('final-8', tester, device);
      await tester.pump();
      expect(find.text(_crownSubtitle), narrow ? findsNothing : findsOneWidget);
      await finish();
      tester.takeException();
    });
  }
}
