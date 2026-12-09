import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: unnecessary_import (this is what proves the package exports the scene)
import 'package:party_host/party_host.dart' show TitleScene, TitleStage;
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/title/title_clock.dart';
import 'package:party_host/src/title/title_scene.dart';
import 'package:party_host/src/title/title_sky.dart';
import 'package:toy_look/toy_look.dart' show CityPalette;

import '../support/all_looks.dart';
import '../support/toy_fonts.dart';

/// TitleScene (startseq slice 2): the sunny look is T1 (day, clouds and rays), the night look is T2 (dusk, lamps lit
/// one by one), the home stage shrinks the title to 0.6, reduced motion draws one still frame, and two scenes with the
/// same clock origin show the same phase.

final _origin = DateTime(2026, 12, 8, 12);
final _midday = DateTime(2026, 12, 8, 12);
final _night = DateTime(2026, 12, 8, 23);

/// The harness runs 0.5 s of frames after it mounts, so the title clock reads that much before its origin: the scene is
/// at t = 0 once [_pump] returns.
final _atZero = _origin.subtract(const Duration(milliseconds: 500));

/// Mounts [screen] at 1280x720 with the title clock pinned to [_origin], in the look [clock] picks.
Future<void> _pump(WidgetTester tester, Widget screen, {DateTime? clock, bool still = false}) async {
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: const Size(1280, 720),
    clock: () => clock ?? _midday,
    screen: screen,
    stillSky: still,
    overrides: [
      titleClockProvider.overrideWithValue(() => _atZero),
      titleClockOriginProvider.overrideWithValue(_origin),
    ],
  );
}

Widget _reduced(Widget child) => Builder(
  builder: (context) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child),
);

Iterable<TitleSkyPainter> _skies(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((paint) => paint.painter).whereType<TitleSkyPainter>();

CityMapView _map(WidgetTester tester) => tester.widget<CityMapView>(find.byType(CityMapView));

double _titleScale(WidgetTester tester) => tester.widget<Transform>(find.byKey(titleScaleKey)).transform.entry(0, 0);

/// Starts the scene's ticker, then runs [seconds] of frames on it.
Future<void> _run(WidgetTester tester, double seconds) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: (seconds * 1000).round()));
}

int _litCount(CityMapView map) {
  final lit = map.lampLit!;
  return cityLampSpots().where((spot) => lit(spot.roadId, spot.tileIndex) > 0).length;
}

void main() {
  setUpAll(loadLookFonts);

  group('look picks the scene', () {
    testWidgets('sunny is T1: day map, a sky painter, no lamp override', (tester) async {
      await _pump(tester, const TitleScene(stage: TitleStage.intro));
      expect(_skies(tester), hasLength(1));
      expect(_map(tester).dusk, isFalse);
      expect(_map(tester).lampLit, isNull);
      expect(_map(tester).daylight, isTrue);
      expect(_map(tester).showNames, isFalse);
      expect(find.text('Thumb Party'), findsWidgets);
    });

    testWidgets('night is T2: dusk map, a lamp override, no sky painter', (tester) async {
      await _pump(tester, const TitleScene(stage: TitleStage.intro), clock: _night);
      expect(_skies(tester), isEmpty);
      expect(_map(tester).dusk, isTrue);
      expect(_map(tester).lampLit, isNotNull);
      expect(_map(tester).daylight, isFalse);
      expect(_map(tester).showNames, isFalse);
    });

    testWidgets('the title map has no tokens', (tester) async {
      await _pump(tester, const TitleScene(stage: TitleStage.intro));
      expect(_map(tester).snapshot.tokens, isEmpty);
    });
  });

  group('T2 lamps', () {
    testWidgets('at 0.3 s only lamps beside tile 4 are lit; by 1.4 s all are', (tester) async {
      await _pump(tester, const TitleScene(stage: TitleStage.intro), clock: _night);
      await _run(tester, 0.3);
      final early = _map(tester).lampLit!;
      final lit = cityLampSpots().where((spot) => early(spot.roadId, spot.tileIndex) > 0).toList();
      expect(lit, isNotEmpty);
      expect(lit.every((spot) => spot.tileIndex == 4), isTrue);
      await tester.pump(const Duration(seconds: 1, milliseconds: 100));
      expect(_litCount(_map(tester)), cityLampSpots().length);
    });
  });

  group('stage', () {
    testWidgets('intro keeps the title at full size', (tester) async {
      await _pump(tester, const TitleScene(stage: TitleStage.intro));
      await _run(tester, 1);
      expect(_titleScale(tester), closeTo(1.0, 1e-6));
    });

    testWidgets('home settles at 0.6 and a change from intro eases there in about 0.4 s', (tester) async {
      final stage = ValueNotifier(TitleStage.intro);
      await _pump(
        tester,
        ValueListenableBuilder<TitleStage>(
          valueListenable: stage,
          builder: (_, value, _) => TitleScene(stage: value),
        ),
      );
      await _run(tester, 0.5);
      expect(_titleScale(tester), closeTo(1.0, 1e-6));
      stage.value = TitleStage.home;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(_titleScale(tester), inExclusiveRange(0.6, 1.0));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_titleScale(tester), closeTo(0.6, 1e-6));
    });

    double backingAlpha(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(find.byKey(titleBackingKey));
      return ((box.decoration as BoxDecoration).color ?? const Color(0x00000000)).a;
    }

    testWidgets('at home the title has a soft backing at about 0.3 alpha, in the sky color by day', (tester) async {
      await _pump(tester, const TitleScene(stage: TitleStage.home));
      await _run(tester, 0.1);
      expect(backingAlpha(tester), closeTo(0.3, 0.05));
      final color = ((tester.widget<DecoratedBox>(find.byKey(titleBackingKey))).decoration as BoxDecoration).color!;
      expect(color.withValues(alpha: 1), CityPalette.sky);
    });

    testWidgets('at the intro the backing is clear, and it fades in as the title goes home', (tester) async {
      final stage = ValueNotifier(TitleStage.intro);
      await _pump(
        tester,
        ValueListenableBuilder<TitleStage>(
          valueListenable: stage,
          builder: (_, value, _) => TitleScene(stage: value),
        ),
      );
      await _run(tester, 0.5);
      expect(backingAlpha(tester), 0.0);
      stage.value = TitleStage.home;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(backingAlpha(tester), closeTo(0.3, 0.05));
    });

    testWidgets('at home the title sits in the top 25 percent of the frame, leaving the lower 60 percent clear', (
      tester,
    ) async {
      await _pump(tester, const TitleScene(stage: TitleStage.home));
      await _run(tester, 0.1);
      final box = tester.getRect(find.byKey(titleBackingKey));
      expect(box.bottom, lessThan(0.4 * 720));
    });

    testWidgets('built at home it starts at 0.6', (tester) async {
      await _pump(tester, const TitleScene(stage: TitleStage.home));
      await _run(tester, 0.1);
      expect(_titleScale(tester), closeTo(0.6, 1e-6));
    });
  });

  group('reduced motion', () {
    testWidgets('T1: no ticker (pumpAndSettle completes), one still sky frame, title at home size', (tester) async {
      await _pump(tester, _reduced(const TitleScene(stage: TitleStage.home)), still: true);
      await tester.pumpAndSettle();
      final sky = _skies(tester).single;
      expect(sky.time.value, titleSkyStillT);
      expect(_titleScale(tester), closeTo(0.6, 1e-6));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('T1 intro: title centered at full size, and it does not bob', (tester) async {
      await _pump(tester, _reduced(const TitleScene(stage: TitleStage.intro)), still: true);
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.byKey(titleScaleKey));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(find.byKey(titleScaleKey)), before);
      expect(_titleScale(tester), closeTo(1.0, 1e-6));
    });

    testWidgets('T2: every lamp is lit at once', (tester) async {
      await _pump(tester, _reduced(const TitleScene(stage: TitleStage.intro)), clock: _night, still: true);
      await tester.pumpAndSettle();
      expect(_litCount(_map(tester)), cityLampSpots().length);
    });
  });

  group('shared clock', () {
    testWidgets('two scenes with the same origin show the same phase', (tester) async {
      await _pump(
        tester,
        const Column(
          children: [
            Expanded(child: TitleScene(stage: TitleStage.intro)),
            Expanded(child: TitleScene(stage: TitleStage.home)),
          ],
        ),
      );
      await _run(tester, 2.5);
      final skies = _skies(tester).toList();
      expect(skies, hasLength(2));
      expect(skies[0].time.value, closeTo(skies[1].time.value, 1e-9));
      expect(skies[0].time.value, closeTo(2.5, 0.05));
    });

    testWidgets('a scene made later starts at the time elapsed since the origin', (tester) async {
      await pumpHostLook(
        tester,
        HostLook.tv,
        size: const Size(1280, 720),
        clock: () => _midday,
        screen: const TitleScene(stage: TitleStage.intro),
        stillSky: false,
        overrides: [
          titleClockProvider.overrideWithValue(() => _origin.add(const Duration(seconds: 29, milliseconds: 500))),
          titleClockOriginProvider.overrideWithValue(_origin),
        ],
      );
      await _run(tester, 0);
      expect(_skies(tester).single.time.value, closeTo(30, 0.05));
    });
  });

  group('a narrow frame', () {
    for (final stage in TitleStage.values) {
      testWidgets('a portrait phone frame lays the ${stage.name} title out without overflow', (tester) async {
        await pumpHostLook(
          tester,
          HostLook.tv,
          size: const Size(393, 852),
          clock: () => _midday,
          screen: TitleScene(stage: stage),
          stillSky: false,
          overrides: [
            titleClockProvider.overrideWithValue(() => _atZero),
            titleClockOriginProvider.overrideWithValue(_origin),
          ],
        );
        await _run(tester, 0.5);
        expect(tester.takeException(), isNull);
        // The text is one line: it is no taller than a single line of its font at the frame's width.
        expect(tester.getSize(find.byKey(titleBackingKey)).height, lessThan(393 * 0.3));
      });
    }
  });
}
