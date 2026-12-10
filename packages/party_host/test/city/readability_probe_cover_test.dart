import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/readability_probe.dart';

/// The probe's rule for covered texts (cityread 4c): a text wholly under a solid ColoredBox that paints after it (a full
/// frame beat over the scoreboard) is not shown to the player, so it is no row and overlaps no text; a see-through cover or
/// a cover that leaves part of the text bare hides nothing.
const _style = TextStyle(fontSize: 20);

Future<List<ReadabilityRow>> _rowsOf(WidgetTester tester, Color cover, {double coverLeft = 0}) async {
  tester.view.physicalSize = const Size(400, 300);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          const Positioned(left: 20, top: 20, child: Text('under', style: _style)),
          Positioned(
            left: coverLeft,
            top: 0,
            right: 0,
            bottom: 0,
            child: ColoredBox(
              color: cover,
              child: const Center(child: Text('over', style: _style)),
            ),
          ),
        ],
      ),
    ),
  );
  return probeReadability(tester, screen: 'cover', size: '400x300');
}

void main() {
  testWidgets('a text under a solid cover is no row', (tester) async {
    final rows = await _rowsOf(tester, const Color(0xFFFFFFFF));
    expect([for (final r in rows) r.text], ['over']);
  });

  testWidgets('a see-through cover hides nothing', (tester) async {
    final rows = await _rowsOf(tester, const Color(0x80FFFFFF));
    expect([for (final r in rows) r.text], containsAll(['under', 'over']));
  });

  testWidgets('a cover that leaves part of the text bare hides nothing', (tester) async {
    final rows = await _rowsOf(tester, const Color(0xFFFFFFFF), coverLeft: 40);
    expect([for (final r in rows) r.text], containsAll(['under', 'over']));
  });
}
