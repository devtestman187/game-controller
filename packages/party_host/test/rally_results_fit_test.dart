import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/score_row.dart';

import 'support/readability_scenes.dart' show mountReadabilityScene;
import 'systest/systest_support.dart' show systestWidgets;

// F7: the rally results card shows all 8 racers on a TV without scrolling.
void main() {
  for (final size in const [Size(1280, 800), Size(1920, 1080)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';

    systestWidgets('the rally results card fits 8 rows with no scroll at $name', (tester) async {
      final finish = await mountReadabilityScene('rally-results-8', tester, size);
      final rows = find.descendant(of: find.byKey(const Key('rallyResults')), matching: find.byType(ScoreRow));
      expect(rows, findsNWidgets(8));

      final scrollable = find.descendant(
        of: find.byKey(const Key('rallyResultsScroll')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.maxScrollExtent, 0.0, reason: 'the card needs no scrolling');

      final viewport = tester.getRect(find.byKey(const Key('rallyResultsScroll')));
      final card = tester.getRect(find.byKey(const Key('rallyResults')));
      expect(card.bottom, lessThanOrEqualTo(viewport.bottom + 0.5), reason: 'card bottom inside its viewport');
      final last = tester.getRect(rows.at(7));
      expect(last.bottom, lessThanOrEqualTo(viewport.bottom + 0.5), reason: 'row 8 bottom inside its viewport');
      expect(last.bottom, lessThanOrEqualTo(size.height), reason: 'row 8 bottom inside the screen');
      await finish();
      tester.takeException();
    });
  }
}
