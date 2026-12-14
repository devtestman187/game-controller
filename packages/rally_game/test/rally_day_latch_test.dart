import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_light_record_support.dart';

/// Lighting standard T2 for the Rally board: the round reads ToyBoardTime once, when it starts, and keeps that time for
/// the whole round. No ToyBoardTime above means night.

void main() {
  testWidgets('with no ToyBoardTime above, the board draws night', (tester) async {
    final painter = await mountBoard(tester, demoView(0), CalmMode.none);
    expect(painter.daylight, isFalse);
  });

  test('a painter made with no flag draws the night record, byte for byte', () async {
    final a = await recordBoard(demoPainter(demoView(1), detail: RallyDetail.normal));
    final b = await recordBoard(demoPainter(demoView(1), detail: RallyDetail.normal));
    expect(a, b);
    expect(a.first, contains('argb=0xff241c5e'));
  });

  testWidgets('a round that starts in a day slot draws day', (tester) async {
    final painter = await mountBoard(tester, demoView(0), CalmMode.none, time: ValueNotifier(ToyTime.day));
    expect(painter.daylight, isTrue);
  });

  testWidgets('a round that starts at night draws night', (tester) async {
    final painter = await mountBoard(tester, demoView(0), CalmMode.none, time: ValueNotifier(ToyTime.night));
    expect(painter.daylight, isFalse);
  });

  testWidgets('a flip from day to night in the middle of the round does not repaint the board', (tester) async {
    final time = ValueNotifier<ToyTime?>(ToyTime.day);
    final before = await mountBoard(tester, demoView(0), CalmMode.none, time: time);
    time.value = ToyTime.night;
    await tester.pump();
    final after = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<RallyBoardPainter>()
        .single;
    expect(after, same(before), reason: 'the board was not rebuilt');
    expect(after.daylight, isTrue);
  });

  testWidgets('a flip from night to day in the middle of the round does not repaint the board', (tester) async {
    final time = ValueNotifier<ToyTime?>(ToyTime.night);
    final before = await mountBoard(tester, demoView(0), CalmMode.none, time: time);
    time.value = ToyTime.day;
    await tester.pump();
    final after = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<RallyBoardPainter>()
        .single;
    expect(after, same(before), reason: 'the board was not rebuilt');
    expect(after.daylight, isFalse);
  });
}
