import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/readability_probe.dart';

/// Small checks of the readability probe itself (the measuring test is readability_test.dart).
void main() {
  ReadabilityRow row(String text, {double px = 20, String clipped = ''}) => ReadabilityRow(
    screen: 's',
    size: '1x1',
    text: text,
    px: px,
    floor: 14,
    lines: 1,
    clipped: clipped,
    overlaps: '',
    isBadge: false,
  );

  test('a listed key that now passes is stale; a listed key that still fails is not', () {
    final rows = [row('ok'), row('bad', px: 10)];
    expect(staleKnownKeys(rows, {'s|1x1|ok', 's|1x1|bad'}), ['s|1x1|ok']);
  });

  test('a listed key with no row at all is stale', () {
    expect(staleKnownKeys([row('ok', px: 10)], {'s|1x1|gone'}), ['s|1x1|gone']);
  });

  testWidgets('a repeated text gets |#2 on its second copy; the first keeps the plain key', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            Text('Same', style: TextStyle(fontSize: 20)),
            Text('Same', style: TextStyle(fontSize: 9)),
            Text('Other', style: TextStyle(fontSize: 20)),
          ],
        ),
      ),
    );
    final rows = probeReadability(tester, screen: 'a', size: 'b');
    expect(rows.map((r) => r.key).toList(), ['a|b|Same', 'a|b|Same|#2', 'a|b|Other']);
    expect(rows[0].passes, isTrue);
    expect(rows[1].failure, 'size');
  });

  testWidgets('a text whose size nothing says is an unknown font and fails', (tester) async {
    await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: Text('Mystery')));
    final rows = probeReadability(tester, screen: 'a', size: 'b');
    expect(rows.single.failure, 'font');
  });

  testWidgets('a text takes its size from the inherited default style', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultTextStyle(style: TextStyle(fontSize: 22), child: Text('Inherited')),
      ),
    );
    final rows = probeReadability(tester, screen: 'a', size: 'b');
    expect(rows.single.px, 22);
    expect(rows.single.passes, isTrue);
  });
}
