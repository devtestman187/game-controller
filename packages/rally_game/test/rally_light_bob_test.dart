import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_light_record_support.dart';

/// Main's Dec 13 target for L3 (stricter than the lighting standard): under calm, the item bob and the car bob hold
/// their t = 0 pose, while the cars' own positions still move. Red until L3-2 sends the bob the light time.

const _later = 1.3;

Future<List<String>> _record(WidgetTester tester, RallyView view, CalmMode mode) async {
  final painter = await mountBoard(tester, view, mode);
  return (await tester.runAsync(() => recordBoard(painter)))!;
}

void main() {
  for (final mode in [CalmMode.system, CalmMode.effectsOff]) {
    testWidgets('under ${mode.name} the items hold their t = 0 pose', (tester) async {
      // Items only: no cars, so nothing but the items could move between the two times.
      final first = await _record(tester, RallyView(track: RallyTrack.loopA, time: 0, cars: const []), mode);
      final later = await _record(tester, RallyView(track: RallyTrack.loopA, time: _later, cars: const []), mode);
      expect(first.length, greaterThan(100));
      expect(firstDifferentLine(later.join('\n'), first.join('\n')), isNull);
    });

    testWidgets('under ${mode.name} a fast car holds its t = 0 pose', (tester) async {
      // Cars only: the track has no items, and the cars stand where they are.
      RallyView at(double t) => RallyView(track: bareTrack, time: t, cars: demoCars(drifting: false));
      final first = await _record(tester, at(0), mode);
      final later = await _record(tester, at(_later), mode);
      expect(first.length, greaterThan(100));
      expect(firstDifferentLine(later.join('\n'), first.join('\n')), isNull);
    });

    testWidgets('under ${mode.name} the cars still move when their positions change', (tester) async {
      RallyView at(double t, double shift) => RallyView(
        track: bareTrack,
        time: t,
        cars: demoCars(shift: shift, drifting: false),
      );
      final first = await _record(tester, at(0, 0), mode);
      final later = await _record(tester, at(_later, 0.4), mode);
      expect(later, isNot(equals(first)));
    });
  }
}
