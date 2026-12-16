import 'dart:math' as math;

import 'package:controller/src/controls_settings.dart';
import 'package:controller/src/providers.dart' show identityProvider;
import 'package:controller/src/ui/controls_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show ToyLook, ToyPalette;
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_app.dart';

/// Race bar S3b: the see-through amount of the phone's race bar is a setting on this phone. Its floor is set by a contrast
/// test (ink on the bar, blended over the darkest and the brightest thing that can be under it, at 4.5:1); the slider row
/// "Race bar" saves on release; the joined phone hands the saved amount to the bar.

double _lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

double _luminance(double r, double g, double b) => 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b);

/// Ink on the bar's paper at [a] over [under], as a contrast ratio. The blend is the paint's: per channel in sRGB.
double _contrastAt(Color ink, Color paper, Color under, double a) {
  double mix(double p, double u) => p * a + u * (1 - a);
  final bg = _luminance(mix(paper.r, under.r), mix(paper.g, under.g), mix(paper.b, under.b));
  final fg = _luminance(ink.r, ink.g, ink.b);
  return (math.max(bg, fg) + 0.05) / (math.min(bg, fg) + 0.05);
}

const _ink = Color(0xFF2B2340);
const _black = Color(0xFF000000);
const _road = Color(0xFFEFE8DC);

const _bar = ValueKey('phone-race-bar');

final _layout = GameLayoutMessage(
  modes: ['halves', 'dpad'],
  defaultMode: 'halves',
  hidden: {ControllerButton.a, ControllerButton.b, ControllerButton.x, ControllerButton.y},
);

FrameMessage _frame(int n, String me) {
  final slots = [RallySlot(me, SlotKind.phone), const RallySlot('p2', SlotKind.phone)];
  final view = RallySim(track: RallyTrack.loopA, slots: slots).view;
  return FrameMessage(n: n, atMs: 1000, snapshot: RallyFrame.of(view).toJson());
}

void main() {
  final paper = ToyLook.build(palette: ToyPalette.sunny, tv: false).colors.paper;

  test('the floor is the smallest 10% step where the ink passes 4.5:1 over black and over the road', () {
    double? floor;
    for (var tenth = 1; tenth <= 10 && floor == null; tenth++) {
      final a = tenth / 10;
      if (_contrastAt(_ink, paper, _black, a) >= 4.5 && _contrastAt(_ink, paper, _road, a) >= 4.5) floor = a;
    }
    expect(floor, isNotNull, reason: 'some step passes');
    expect(ControlsSettings.minRaceBarOpacity, closeTo(floor!, 1e-9), reason: 'the constant is the measured floor');
    expect(ControlsSettings.defaultRaceBarOpacity, closeTo(math.max(floor + 0.1, 0.7), 1e-9));
    // One step under the floor fails over black: the floor is not just the first step.
    expect(_contrastAt(_ink, paper, _black, floor - 0.1), lessThan(4.5));
    // The default and 100% pass too.
    expect(_contrastAt(_ink, paper, _black, ControlsSettings.defaultRaceBarOpacity), greaterThanOrEqualTo(4.5));
    expect(_contrastAt(_ink, paper, _black, 1.0), greaterThanOrEqualTo(4.5));
  });

  group('the setting', () {
    test('saves as raceBarOpacity and loads back', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(ControlsSettings.load(prefs).raceBarOpacity, ControlsSettings.defaultRaceBarOpacity);
      await const ControlsSettings(raceBarOpacity: 0.8).save(prefs);
      expect(prefs.getDouble('raceBarOpacity'), 0.8);
      expect(ControlsSettings.load(prefs).raceBarOpacity, 0.8);
      // The controls' own amount is untouched by it.
      expect(ControlsSettings.load(prefs).opacity, ControlsSettings.defaultOpacity);
    });

    test('is kept between the floor and 100%', () async {
      SharedPreferences.setMockInitialValues({'raceBarOpacity': 0.1});
      var prefs = await SharedPreferences.getInstance();
      expect(ControlsSettings.load(prefs).raceBarOpacity, ControlsSettings.minRaceBarOpacity);
      SharedPreferences.setMockInitialValues({'raceBarOpacity': 3.0});
      prefs = await SharedPreferences.getInstance();
      expect(ControlsSettings.load(prefs).raceBarOpacity, 1.0);
    });

    test('copyWith changes one amount and keeps the other', () {
      const s = ControlsSettings(opacity: 0.3, raceBarOpacity: 0.9);
      expect(s.copyWith(raceBarOpacity: 0.7).opacity, 0.3);
      expect(s.copyWith(opacity: 0.4).raceBarOpacity, 0.9);
    });
  });

  testWidgets('the Race bar slider row runs floor to 100% in 10% steps and saves on release only', (tester) async {
    final app = await pumpApp(tester, paired: true);
    await openSettings(tester);
    final slider = find.byKey(const Key('raceBarOpacitySlider'));
    await scrollTo(tester, slider);
    expect(find.text('Race bar'), findsOneWidget);
    final w = tester.widget<Slider>(slider);
    expect(w.min, ControlsSettings.minRaceBarOpacity);
    expect(w.max, 1.0);
    expect(w.divisions, ((1.0 - ControlsSettings.minRaceBarOpacity) * 10).round(), reason: '10% steps');
    expect(w.value, ControlsSettings.defaultRaceBarOpacity);

    final rect = tester.getRect(slider);
    const overlay = 24.0;
    final track = rect.width - 2 * overlay;
    final frac = (w.value - w.min) / (w.max - w.min);
    final drag = await tester.startGesture(Offset(rect.left + overlay + track * frac, rect.center.dy));
    await drag.moveBy(Offset(track * (1 - frac), 0));
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, closeTo(1.0, 1e-9), reason: 'the thumb follows the finger');
    expect(app.prefs.getDouble('raceBarOpacity'), isNull, reason: 'nothing is saved while the finger is down');
    await drag.up();
    await tester.pump();
    expect(app.prefs.getDouble('raceBarOpacity'), closeTo(1.0, 1e-9), reason: 'saved on release');
    expect(find.text('100%'), findsWidgets);
  });

  testWidgets('a saved race bar amount comes back on the next launch', (tester) async {
    await pumpApp(tester, paired: true, saved: {'raceBarOpacity': 0.8});
    await openSettings(tester);
    final slider = find.byKey(const Key('raceBarOpacitySlider'));
    await scrollTo(tester, slider);
    expect(tester.widget<Slider>(slider).value, 0.8);
  });

  for (final amount in [0.8, 1.0]) {
    testWidgets('a joined phone draws the race bar at the saved amount, $amount', (tester) async {
      final app = await pumpApp(
        tester,
        paired: true,
        screen: const Size(844, 390),
        saved: {'statsConsent': true, 'raceBarOpacity': amount},
      );
      app.client.emit(connected);
      app.client.setLayout(_layout);
      await settle(tester);
      app.client.nowMs = 1000;
      app.client.viewStart(
        ViewStartMessage(
          game: rallyModule.id,
          snapshotVersion: rallyModule.snapshotVersion,
          setup: const {},
          hz: 60,
          round: 1,
          rounds: 3,
        ),
      );
      await settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(ControlsLayer)));
      app.client.viewFrame(_frame(0, container.read(identityProvider).controllerId));
      await settle(tester);
      final fill = (tester.widget<Container>(find.byKey(_bar)).decoration! as BoxDecoration).color!;
      expect(fill.a, closeTo(amount, 0.01), reason: 'the bar paper is at the saved amount');
    });
  }
}
