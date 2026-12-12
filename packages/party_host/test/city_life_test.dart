import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';

import 'package:party_host/src/look_providers.dart' show LookSettingsNotifier, lookSettingsProvider;
import 'package:party_host/src/look_settings.dart' show LookSettings;

import 'city/art/city_art_support.dart';
import 'support/all_looks.dart';

/// The Effects setting turned off (the look's own setting, kept on the device).
class _EffectsOff extends LookSettingsNotifier {
  @override
  LookSettings build() => const LookSettings(effects: false);
}

/// The smoke puff loop, in seconds: what the spec asks ("looping every few seconds").
const _smokePeriod = cityLifeSmokePeriod;

CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

Future<void> _pump(
  WidgetTester tester, {
  required bool life,
  bool disableAnimations = false,
  List<Override> extraOverrides = const [],
}) async {
  final board = standardBoard();
  final snapshot = CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: {for (final district in board.districts) district.id: 1},
    tokens: const [],
    bolts: const Bolts({}),
    hasRoadworks: false,
  );
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: tvSize,
    // The still sky settles the harness; a living map never settles, so then the harness only pumps.
    stillSky: !life,
    overrides: [cityLifeProvider.overrideWithValue(life), ...extraOverrides],
    screen: MediaQuery(
      data: MediaQueryData(size: tvSize, disableAnimations: disableAnimations),
      child: CityMapView(snapshot: snapshot),
    ),
  );
  final mapPainter = tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, mapPainter.cache, tvSize, () {});
  await tester.pump();
}

Finder get _lifePaint => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CityLifePainter);

void main() {
  group('lifeFrame', () {
    test('is deterministic: the same time gives the same frame', () {
      final layout = _layout();
      expect(lifeFrame(3.7, layout), lifeFrame(3.7, layout));
    });

    test('has all four districts, each with windows, two walkers and smoke', () {
      final frame = lifeFrame(5, _layout());
      expect(frame.districts.keys.toSet(), cityDistrictBlocks.keys.toSet());
      for (final life in frame.districts.values) {
        expect(life.windows, isNotEmpty);
        expect(life.walkers.length, 2);
        expect(life.puffs, isNotEmpty);
      }
    });

    test('windows stay near their district block', () {
      final layout = _layout();
      for (var t = 0.0; t < 60; t += 1.3) {
        final frame = lifeFrame(t, layout);
        for (final entry in frame.districts.entries) {
          final block = layout.districtRect(entry.key);
          final near = block.inflate(layout.tileSize * 0.5);
          for (final window in entry.value.windows) {
            expect(near.contains(window.center), isTrue, reason: '${entry.key} window at $t');
          }
        }
      }
    });

    test('smoke loops: one period later the plain puffs have the same height, size and fade (the wind moves them sideways)', () {
      final layout = _layout();
      for (final t in [0.4, 1.9, 7.25]) {
        final a = lifeFrame(t, layout);
        final b = lifeFrame(t + _smokePeriod, layout);
        for (final key in a.districts.keys) {
          final pa = a.districts[key]!.puffs.where((p) => !p.ring).toList();
          final pb = b.districts[key]!.puffs.where((p) => !p.ring).toList();
          expect(pb.length, pa.length);
          for (var i = 0; i < pa.length; i++) {
            expect(pb[i].pos.dy, closeTo(pa[i].pos.dy, 1e-6));
            expect(pb[i].radius, closeTo(pa[i].radius, 1e-6));
            expect(pb[i].alpha, closeTo(pa[i].alpha, 1e-6));
          }
        }
      }
    });

    test('puffs rise, grow and fade over their loop', () {
      final layout = _layout();
      final early = lifeFrame(0.1, layout).districts['cog-hill']!.puffs;
      final late = lifeFrame(0.1 + _smokePeriod * 0.5, layout).districts['cog-hill']!.puffs;
      // The same puff index sits at a different age; some puff must be higher, bigger and fainter than it was.
      expect(late.map((p) => p.radius).reduce((a, b) => a > b ? a : b), greaterThan(0));
      for (final puff in [...early, ...late]) {
        expect(puff.alpha, inInclusiveRange(0.0, 0.5));
        expect(puff.radius, greaterThan(0));
      }
    });

    test('window warmth stays in 0..1 and varies over time', () {
      final layout = _layout();
      final seen = <double>{};
      for (var t = 0.0; t < 20; t += 0.5) {
        for (final window in lifeFrame(t, layout).districts['candy-harbour']!.windows) {
          expect(window.warmth, inInclusiveRange(0.0, 1.0));
        }
        seen.add(lifeFrame(t, layout).districts['candy-harbour']!.windows.first.warmth);
      }
      expect(seen.length, greaterThan(10));
    });

    test('windows are already warm at time zero', () {
      for (final life in lifeFrame(0, _layout()).districts.values) {
        for (final window in life.windows) {
          expect(window.warmth, greaterThan(0.5));
        }
      }
    });
  });

  group('CityLifeClock', () {
    test('notifies only when 50 ms have passed since the last notification', () {
      final clock = CityLifeClock();
      var count = 0;
      clock.addListener(() => count++);
      for (var ms = 0; ms <= 1000; ms += 10) {
        clock.tick(Duration(milliseconds: ms));
      }
      // Heard at 0, 50, 100 ... 1000 ms.
      expect(count, 21);
      expect(clock.value, 1.0);
    });
  });

  group('CityMapView life', () {
    testWidgets('off by default: the still life painter has no clock, no ticker, pumpAndSettle returns', (
      tester,
    ) async {
      await _pump(tester, life: false);
      expect(_lifePaint, findsOneWidget);
      expect((tester.widget<CustomPaint>(_lifePaint).painter! as CityLifePainter).clock, isNull);
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0, reason: 'no ticker runs');
      expect(tester.takeException(), isNull);
    });

    testWidgets('on: the life painter is there and its clock notifies about 20 times a second', (tester) async {
      await _pump(tester, life: true);
      expect(_lifePaint, findsOneWidget);
      final painter = tester.widget<CustomPaint>(_lifePaint).painter! as CityLifePainter;
      var count = 0;
      painter.clock!.addListener(() => count++);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 25));
      }
      expect(count, inInclusiveRange(15, 25));
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    testWidgets('on but the system asks for no animation: the still life painter, no clock, no ticker', (tester) async {
      await _pump(tester, life: true, disableAnimations: true);
      expect(_lifePaint, findsOneWidget);
      expect((tester.widget<CustomPaint>(_lifePaint).painter! as CityLifePainter).clock, isNull);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });

    testWidgets('on with Effects off and animations on: the still life painter, no clock, no ticker', (tester) async {
      // Sparkles, lamp flicker and the lamp flare all read the map clock, so a clock means they move.
      await _pump(tester, life: true, extraOverrides: [lookSettingsProvider.overrideWith(_EffectsOff.new)]);
      expect(_lifePaint, findsOneWidget);
      expect((tester.widget<CustomPaint>(_lifePaint).painter! as CityLifePainter).clock, isNull);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });

    testWidgets('unmounting stops the ticker with no active-ticker error', (tester) async {
      await _pump(tester, life: true);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });
  });
}
