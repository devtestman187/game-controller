import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'support/pump_app.dart';

void main() {
  group('the status pill draws StatusMessage.ticks as marks on its bar', () {
    for (final screen in [const Size(640, 360), const Size(852, 393)]) {
      testWidgets('at ${screen.width.toInt()} x ${screen.height.toInt()}: a mark at 0.4 and one at 0.8', (
        tester,
      ) async {
        final app = await pumpApp(tester, paired: true, screen: screen);
        app.client.emit(connected);
        await settle(tester);
        app.client.setStatus(StatusMessage(text: '1st Lap 2/5', progress: 0.5, ticks: [0.4, 0.8]));
        await settle(tester);

        final bar = tester.getRect(find.byKey(const Key('statusProgress')));
        final marks = find.byKey(const Key('statusTick'));
        expect(marks, findsNWidgets(2));
        final xs = [for (final m in marks.evaluate()) tester.getCenter(find.byWidget(m.widget)).dx]..sort();
        expect(xs[0], closeTo(bar.left + 0.4 * bar.width, 1.0));
        expect(xs[1], closeTo(bar.left + 0.8 * bar.width, 1.0));
        for (final m in marks.evaluate()) {
          final size = tester.getSize(find.byWidget(m.widget));
          expect(size.width, greaterThanOrEqualTo(2), reason: 'wide enough to see');
          expect(size.height, greaterThan(bar.height), reason: 'taller than the bar, so it shows against it');
        }
      });
    }

    testWidgets('no ticks, no marks', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected);
      await settle(tester);
      app.client.setStatus(StatusMessage(text: '1:23 left', progress: 0.7));
      await settle(tester);
      expect(find.byKey(const Key('statusProgress')), findsOneWidget);
      expect(find.byKey(const Key('statusTick')), findsNothing);
    });
  });
}
