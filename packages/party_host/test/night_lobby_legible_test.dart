import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/lobby_harness.dart';

/// Polish B5: the lobby's title and the players' names are drawn straight on the dark-navy map, so their ink must be light
/// enough to read there (WCAG contrast ratio of at least 4.5).
void main() {
  // The map's dark navy ground, as drawn behind the header and the strip (written out, not read from the code under test).
  const navy = Color(0xFF241C5E);

  double channel(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double luminance(Color c) => 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  double contrast(Color a, Color b) {
    final la = luminance(a);
    final lb = luminance(b);
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  testWidgets('the title and each player name read over the navy map', (tester) async {
    await pumpLobby(tester, size: const Size(1280, 800));
    await tester.pump(const Duration(seconds: 1));
    for (final text in ['Party night', 'Phone 1', 'Phone 2', 'Phone 3']) {
      final finder = find.text(text);
      expect(finder, findsOneWidget, reason: text);
      final ink = tester.widget<Text>(finder).style!.color!;
      expect(contrast(ink, navy), greaterThanOrEqualTo(4.5), reason: '$text ink $ink on the navy map');
    }
  });
}
