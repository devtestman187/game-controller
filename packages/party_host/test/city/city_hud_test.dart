import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/city_hud.dart';
import 'package:party_host/src/ui/city_hud_info.dart';
import 'package:party_host/src/ui/host_frame.dart';

import '../support/all_looks.dart';

/// The frames the HUD is drawn in, with the scale their HostFrame gives and whether it is the phone host:
/// the TV, the tablet and the landscape phone.
const _frames = <({Size frame, double scale, bool phone})>[
  (frame: Size(960, 540), scale: 2.0, phone: false),
  (frame: Size(960, 600), scale: 1.333, phone: false),
  (frame: Size(1200, 540), scale: 0.667, phone: true),
];

/// The Bolts strip's top edge in stage units: the board's bottom vertex is 918, the strip starts here.
const _stripTopUnits = 930.0;

/// The least font sizes in physical px: the digits, and every other text.
const _minDigitsPx = 24.0;
const _minTextPx = 12.0;

/// The party the pump draws: the 2nd game of 5, 14 of 30 seconds left, 5 of 8 locked in.
const _secondsLeft = 14;
const _totalSeconds = 30;
const _game = 2;
const _games = 5;
const _locked = 5;
const _eightSeats = 8;

/// How far two shapes may overlap, in px, before they count as meeting: floating point noise.
const _touchEpsilon = 1e-6;

Rect _units(CityStage stage, double left, double top, double width, double height) => Rect.fromLTWH(
  stage.origin.dx + left * stage.unit,
  stage.origin.dy + top * stage.unit,
  width * stage.unit,
  height * stage.unit,
);

/// Whether [rect] and the convex [polygon] share area (separating axis test).
bool _meets(Rect rect, List<Offset> polygon) {
  final corners = [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
  final axes = <Offset>[const Offset(1, 0), const Offset(0, 1)];
  for (var i = 0; i < polygon.length; i++) {
    final edge = polygon[(i + 1) % polygon.length] - polygon[i];
    axes.add(Offset(-edge.dy, edge.dx));
  }
  for (final axis in axes) {
    double lo(List<Offset> points) =>
        points.map((p) => p.dx * axis.dx + p.dy * axis.dy).reduce((a, b) => a < b ? a : b);
    double hi(List<Offset> points) =>
        points.map((p) => p.dx * axis.dx + p.dy * axis.dy).reduce((a, b) => a > b ? a : b);
    final length = axis.distance;
    if (hi(corners) <= lo(polygon) + _touchEpsilon * length || hi(polygon) <= lo(corners) + _touchEpsilon * length) {
      return false;
    }
  }
  return true;
}

Future<void> _pump(
  WidgetTester tester,
  HostLook look,
  ({Size frame, double scale, bool phone}) f, {
  bool isReveal = false,
}) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  final screen = HostFrameInfo(
    scale: f.scale,
    frame: f.frame,
    child: SizedBox.fromSize(
      size: f.frame,
      child: CityHud(
        info: CityHudInfo(
          secondsLeft: _secondsLeft,
          totalSeconds: _totalSeconds,
          game: _game,
          games: _games,
          locked: _locked,
          seats: _eightSeats,
          isReveal: isReveal,
        ),
      ),
    ),
  );
  await pumpHostLook(tester, look, screen: screen, size: f.frame);
  await tester.pump();
}

double _fontPx(WidgetTester tester, String key, double scale) =>
    (tester.widget<Text>(find.byKey(Key(key))).style?.fontSize ?? 0) * scale;

void main() {
  test('the HUD rooms are the spec numbers in stage units, scaled and shifted to the stage, at all three frames', () {
    for (final f in _frames) {
      final stage = CityStage.fit(f.frame);
      final rects = cityHudRects(stage: stage, phone: f.phone, pixelRatio: f.scale);
      final reason = 'frame ${f.frame}';
      expect(rects.title, _units(stage, 48, 36, f.phone ? 720 : 640, 82), reason: reason);
      final radius = f.phone ? 110.0 : 90.0;
      expect(rects.dial, _units(stage, 1782 - radius, 126 - radius, 2 * radius, 2 * radius), reason: reason);
      expect(rects.legend, _units(stage, 48, 780, f.phone ? 470 : 360, 150), reason: reason);
      final lockedWidth = f.phone ? 460.0 : 420.0;
      expect(rects.locked, _units(stage, 1860 - lockedWidth, 830, lockedWidth, 64), reason: reason);
    }
  });

  test('no HUD room meets another, a board tile or the Bolts strip, and all lie inside the stage', () {
    for (final f in _frames) {
      final stage = CityStage.fit(f.frame);
      final rects = cityHudRects(stage: stage, phone: f.phone, pixelRatio: f.scale);
      final named = {
        'title': rects.title,
        'dial': rects.dial,
        'legend': rects.legend,
        'locked': rects.locked,
        'timeUp': rects.timeUp,
      };
      final strip = _units(stage, 0, _stripTopUnits, cityStageWidth, cityStageHeight - _stripTopUnits);
      final names = named.keys.toList();
      for (var i = 0; i < names.length; i++) {
        final rect = named[names[i]]!;
        final reason = '${names[i]} at ${f.frame}';
        expect(stage.rect.contains(rect.topLeft) && stage.rect.contains(rect.bottomRight), isTrue, reason: reason);
        expect(rect.overlaps(strip), isFalse, reason: 'strip: $reason');
        for (var j = i + 1; j < names.length; j++) {
          expect(rect.overlaps(named[names[j]]!), isFalse, reason: '$reason vs ${names[j]}');
        }
        for (var gx = 0; gx < cityGridSide; gx++) {
          for (var gy = 0; gy < cityGridSide; gy++) {
            expect(_meets(rect, stage.diamond((gx: gx, gy: gy))), isFalse, reason: '$reason tile $gx,$gy');
          }
        }
      }
    }
  });

  testWidgets('choosing shows the title, the seconds, the locked count and the two legend rows in every look', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, _frames.first);
      expect(tester.widget<Text>(find.byKey(const Key('cityHudTitle'))).data, 'Build stop · game 2 of 5');
      expect(tester.widget<Text>(find.byKey(const Key('stopTimer'))).data, '14');
      expect(find.text('5 of 8 locked in'), findsOneWidget);
      expect(find.byKey(const Key('cityHudLocked')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('cityHudLegendBuilt'))).data, 'Built road');
      expect(tester.widget<Text>(find.byKey(const Key('cityHudLegendUnbuilt'))).data, 'Not built yet');
      expect(find.byKey(const Key('cityHudLegend')), findsOneWidget);
      expect(find.byKey(const Key('stopTimeUp')), findsNothing);
      expect(tester.takeException(), isNull, reason: '$look');
    });
  });

  testWidgets('the reveal shows 0 and Time is up, and hides the locked-in pill, in every look', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, _frames.first, isReveal: true);
      expect(tester.widget<Text>(find.byKey(const Key('stopTimer'))).data, '0');
      expect(find.byKey(const Key('stopTimeUp')), findsOneWidget);
      expect(find.text(ShopText.timeUp), findsOneWidget);
      expect(find.byKey(const Key('cityHudLocked')), findsNothing);
      expect(find.text('Build stop · game 2 of 5'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$look');
    });
  });

  testWidgets('at every frame the digits draw at 24 physical px or more and the other texts at 12 or more', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        for (final reveal in [false, true]) {
          await _pump(tester, look, f, isReveal: reveal);
          final reason = '$look ${f.frame} reveal $reveal';
          expect(_fontPx(tester, 'stopTimer', f.scale), greaterThanOrEqualTo(_minDigitsPx), reason: reason);
          for (final key in ['cityHudLegendBuilt', 'cityHudLegendUnbuilt']) {
            expect(_fontPx(tester, key, f.scale), greaterThanOrEqualTo(_minTextPx), reason: '$key $reason');
          }
          for (final key in ['cityHudTitle', if (reveal) 'stopTimeUp' else 'cityHudLocked']) {
            expect(_fontPx(tester, key, f.scale), greaterThanOrEqualTo(_minTextPx), reason: '$key $reason');
          }
          expect(tester.takeException(), isNull, reason: reason);
        }
      }
    });
  });
}
