import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_light_record_support.dart';

/// T1 of the lighting standard for Rally (L3-1): under calm, the scenery, glow, pool and tree-shadow layers hold
/// still. The board here has no cars and no items, so these layers are all that can change between two times.
/// The record (every draw call) and the pixel digest of the board must be the same at t and t + 1 s.

RallyView _bare(double t) => RallyView(track: bareTrack, time: t, cars: const []);

Future<(List<String>, String)> _frame(WidgetTester tester, double t, CalmMode mode) async {
  final painter = await mountBoard(tester, _bare(t), mode);
  return (await tester.runAsync(() async => (await recordBoard(painter), await rasterLine(painter))))!;
}

void main() {
  for (final mode in [CalmMode.system, CalmMode.effectsOff]) {
    testWidgets('under ${mode.name} the layers record the same calls and digest at t and t + 1 s', (tester) async {
      final (callsA, digestA) = await _frame(tester, 3.2, mode);
      final (callsB, digestB) = await _frame(tester, 4.2, mode);
      expect(callsA.length, greaterThan(100), reason: 'the layers must really have drawn');
      expect(firstDifferentLine(callsB.join('\n'), callsA.join('\n')), isNull);
      expect(digestB, digestA);
    });
  }

  testWidgets('control: with no calm the layers do move between t and t + 1 s', (tester) async {
    final (callsA, digestA) = await _frame(tester, 3.2, CalmMode.none);
    final (callsB, digestB) = await _frame(tester, 4.2, CalmMode.none);
    expect(callsB, isNot(equals(callsA)));
    expect(digestB, isNot(digestA));
  });
}
