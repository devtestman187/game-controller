import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_light_record_support.dart';

/// The day light record of the Rally board (lighting standard T2, L3b-1): the same cells as rally_light_record_test.dart
/// with the day flag on, in fixtures of their own (rally_light_record_day_*). The night fixtures stay untouched.
///
/// The cell tests compare with a fixture, so a missing fixture is written and fails once. The tests below them hold
/// values from the spec (City's day colors, no pools, no halos) that do not come from the fixtures.

Future<void> _cell(WidgetTester tester, String name, RallyDetail detail, double t) async {
  final lines = await tester.runAsync(() async {
    final view = demoView(t);
    final record = await recordLayers(view, detail: detail, daylight: true);
    final painter = demoPainter(
      view,
      detail: detail,
      pools: detail == RallyDetail.normal ? RallyLightPools() : null,
      daylight: true,
    );
    final raster = await rasterLine(painter);
    painter.pools?.dispose();
    return ['## $name detail=${detail.name} t=${fixed(t)}', ...record, raster];
  });
  expectFixture(name, lines!);
}

/// The lines of [lines] between the marks `-- scenery` and `-- images`.
List<String> _sceneryLines(List<String> lines) {
  final from = lines.indexOf('-- scenery');
  final to = lines.indexOf('-- images');
  return lines.sublist(from + 1, to);
}

void main() {
  testWidgets(
    'day, normal detail at t = 0 matches its fixture',
    (tester) => _cell(tester, 'day_normal_t0', RallyDetail.normal, 0),
  );

  testWidgets(
    'day, normal detail at t = 2.5 s matches its fixture',
    (tester) => _cell(tester, 'day_normal_t2_5', RallyDetail.normal, 2.5),
  );

  testWidgets(
    'day, low detail at t = 0 matches its fixture',
    (tester) => _cell(tester, 'day_low_t0', RallyDetail.low, 0),
  );

  testWidgets('the day board paints the sky-blue backdrop first (CityDayPalette.backdrop 0xFF9ED8F5)', (tester) async {
    final lines = await tester.runAsync(
      () => recordBoard(demoPainter(demoView(0), detail: RallyDetail.normal, daylight: true)),
    );
    expect(lines!.first, startsWith('drawRect rect(0.00,0.00,960.00,540.00)'));
    expect(lines.first, contains('argb=0xff9ed8f5'));
  });

  testWidgets('the night board still paints the indigo backdrop (0xFF241C5E)', (tester) async {
    final lines = await tester.runAsync(() => recordBoard(demoPainter(demoView(0), detail: RallyDetail.normal)));
    expect(lines!.first, contains('argb=0xff241c5e'));
  });

  testWidgets('by day there are no lamp pools: the pool cache is never built', (tester) async {
    await tester.runAsync(() async {
      final pools = RallyLightPools();
      await recordBoard(demoPainter(demoView(0), detail: RallyDetail.normal, pools: pools, daylight: true));
      expect(pools.builds, 0);
      expect(pools.image, isNull);
      final night = RallyLightPools();
      await recordBoard(demoPainter(demoView(0), detail: RallyDetail.normal, pools: night));
      expect(night.builds, 1, reason: 'the night board still builds its pools');
      pools.dispose();
      night.dispose();
    });
  });

  testWidgets('by day the scenery has no glow halos and no lamp glow; at night it has both', (tester) async {
    final lines = await tester.runAsync(() async {
      final day = await recordLayers(demoView(0), detail: RallyDetail.normal, daylight: true);
      final night = await recordLayers(demoView(0), detail: RallyDetail.normal);
      return (_sceneryLines(day), _sceneryLines(night));
    });
    final (day, night) = lines!;
    expect(day.where((l) => l.contains('blend=lighten')), isEmpty, reason: 'no flower or berry halo by day');
    expect(day.where((l) => l.contains('shader=Gradient')), isEmpty, reason: 'no radial lamp glow by day');
    expect(night.where((l) => l.contains('blend=lighten')), isNotEmpty);
    expect(night.where((l) => l.contains('shader=Gradient')), isNotEmpty);
  });

  testWidgets("by day the trees use City's wood trunk, day leaves and day flowers; at night they do not", (
    tester,
  ) async {
    final lines = await tester.runAsync(() async {
      final day = await recordLayers(demoView(0), detail: RallyDetail.normal, daylight: true);
      final night = await recordLayers(demoView(0), detail: RallyDetail.normal);
      return (_sceneryLines(day).join('\n'), _sceneryLines(night).join('\n'));
    });
    final (day, night) = lines!;
    for (final color in [
      'argb=0xff8a5a3a', // the day trunk (wood)
      'argb=0xff1e8f4a', // a day leaf green
      'argb=0xff3fbf3f', // a day leaf green
      'argb=0xff8fe04a', // a day leaf green
      'argb=0xffff5fa2', // a day flower pink
      'argb=0xffff6b4a', // a day flower coral
    ]) {
      expect(day, contains(color), reason: color);
      expect(night, isNot(contains(color)), reason: 'not at night: $color');
    }
  });
}
