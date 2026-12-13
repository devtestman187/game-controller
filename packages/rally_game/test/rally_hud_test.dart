import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

const _phoneBody = Color(0xFFE03030);
const _cpuBody = Color(0xFF3060E0);

RallyCarView _car(String id, {required int place, int lap = 0, int bolts = 0, SlotKind kind = SlotKind.phone}) =>
    RallyCarView(
      id: id,
      x: 0,
      y: 0,
      heading: 0,
      speed: 0,
      driftTier: 0,
      boostRemaining: 0,
      progress: 0,
      lap: lap,
      bolts: bolts,
      place: place,
      kind: kind,
    );

/// Three cars listed out of place order: c1 is second, c2 leads, c3 is a computer car in third.
RallyView _threeCars() => RallyView(
  track: RallyTrack.loopA,
  time: 83.4,
  laps: 3,
  cars: [
    _car('c1', place: 2, lap: 1, bolts: 4),
    _car('c2', place: 1, lap: 1, bolts: 7),
    _car('c3', place: 3, kind: SlotKind.cpu),
  ],
);

const _threeRoster = {'c1': 'Rider One', 'c2': 'Rider Two', 'c3': 'Computer Lane'};

Map<String, RallyCarLook> _threeLooks() => const {
  'c1': RallyCarLook(body: _phoneBody),
  'c2': RallyCarLook(body: _phoneBody),
  'c3': RallyCarLook(body: _cpuBody, cpu: true),
};

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  required RallyView view,
  required Map<String, RallyCarLook> looks,
  required Map<String, String> roster,
  Map<String, String> cpuNames = const {},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
        child: SizedBox.fromSize(
          size: size,
          child: RallyHud(view: view, looks: looks, roster: roster, cpuNames: cpuNames),
        ),
      ),
    ),
  );
}

/// Every Text on screen: its font size is at least 2.5% of [h], and it takes at most 2 lines.
void _expectTextRules(WidgetTester tester, double h) {
  final texts = find.byType(Text);
  final count = texts.evaluate().length;
  expect(count, greaterThan(0));
  for (var i = 0; i < count; i++) {
    final para = tester.renderObject<RenderParagraph>(texts.at(i));
    final span = para.text as TextSpan;
    final style = span.style!;
    final label = span.toPlainText();
    expect(style.fontSize!, greaterThanOrEqualTo(0.025 * h), reason: 'font size of "$label"');
    final oneLine = TextPainter(
      text: TextSpan(text: 'Ag', style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    expect(para.size.height, lessThanOrEqualTo(2 * oneLine.height + 0.5), reason: 'lines of "$label"');
  }
  expect(tester.takeException(), isNull);
}

void main() {
  for (final size in const [Size(1280, 800), Size(1920, 1080)]) {
    testWidgets('pills, strip, CPU suffix and bolts show at ${size.width.toInt()}x${size.height.toInt()}', (
      tester,
    ) async {
      await _pump(
        tester,
        size,
        view: _threeCars(),
        looks: _threeLooks(),
        roster: _threeRoster,
        cpuNames: const {'c3': 'Blue'},
      );

      expect(tester.widget<Text>(find.byKey(const ValueKey('lap'))).data, 'Lap 2/3'); // TODO-owner: draft word
      expect(tester.widget<Text>(find.byKey(const ValueKey('time'))).data, '1:23');
      expect(tester.widget<Text>(find.byKey(const ValueKey('bolts-c2'))).data, '7');
      expect(tester.widget<Text>(find.byKey(const ValueKey('bolts-c1'))).data, '4');
      expect(tester.widget<Text>(find.byKey(const ValueKey('name-c3'))).data, 'Blue CPU');
      expect(tester.widget<Text>(find.byKey(const ValueKey('name-c1'))).data, 'Rider One');

      final top = [
        for (final id in ['c2', 'c1', 'c3']) tester.getRect(find.byKey(ValueKey('row-$id'))).top,
      ];
      expect(top[0], lessThan(top[1]), reason: 'c2 (place 1) above c1 (place 2)');
      expect(top[1], lessThan(top[2]), reason: 'c1 (place 2) above c3 (place 3)');

      for (final id in ['c1', 'c2', 'c3']) {
        expect(tester.getSize(find.byKey(ValueKey('bolt-$id'))).height, greaterThanOrEqualTo(0.02 * size.height));
      }
      _expectTextRules(tester, size.height);
    });
  }

  testWidgets('a long name takes at most 2 lines and nothing overflows at 1920x1080', (tester) async {
    final view = RallyView(
      track: RallyTrack.loopA,
      time: 5,
      laps: 3,
      cars: [_car('c1', place: 1, lap: 2, bolts: 12), _car('c2', place: 2, lap: 2, bolts: 3)],
    );
    await _pump(
      tester,
      const Size(1920, 1080),
      view: view,
      looks: const {
        'c1': RallyCarLook(body: _phoneBody),
        'c2': RallyCarLook(body: _cpuBody),
      },
      roster: const {
        'c1': 'Captain Extraordinarily Long Name That Goes On For Quite A While Indeed',
        'c2': 'Rider Two',
      },
    );
    expect(tester.widget<Text>(find.byKey(const ValueKey('time'))).data, '0:05');
    _expectTextRules(tester, 1080);
  });

  testWidgets('a long name takes at most 2 lines and nothing overflows at 1280x800 with 8 players', (tester) async {
    const size = Size(1280, 800);
    final cars = [for (var i = 1; i <= 8; i++) _car('p$i', place: i, lap: 2, bolts: i)];
    final view = RallyView(track: RallyTrack.loopA, time: 5, laps: 3, cars: cars);
    final looks = {for (final car in cars) car.id: const RallyCarLook(body: _phoneBody)};
    final roster = {
      for (final car in cars)
        car.id: car.id == 'p1'
            ? 'Captain Extraordinarily Long Name That Goes On For Quite A While Indeed'
            : 'Rider ${car.id}',
    };
    await _pump(tester, size, view: view, looks: looks, roster: roster);
    expect(tester.widget<Text>(find.byKey(const ValueKey('time'))).data, '0:05');
    _expectTextRules(tester, size.height);
  });

  testWidgets('eight cars at 1280x800 stay inside the screen and do not overlap', (tester) async {
    const size = Size(1280, 800);
    final cars = [for (var i = 1; i <= 8; i++) _car('p$i', place: i, lap: 1, bolts: i)];
    final view = RallyView(track: RallyTrack.loopA, time: 240, laps: 3, cars: cars);
    final looks = {for (final car in cars) car.id: const RallyCarLook(body: _phoneBody)};
    final roster = {for (final car in cars) car.id: 'Rider ${car.id}'};
    await _pump(tester, size, view: view, looks: looks, roster: roster);

    final screen = Offset.zero & size;
    final rects = [for (var i = 1; i <= 8; i++) tester.getRect(find.byKey(ValueKey('row-p$i')))];
    for (var i = 0; i < rects.length; i++) {
      expect(screen.contains(rects[i].topLeft), isTrue, reason: 'row ${i + 1} top-left');
      expect(screen.contains(rects[i].bottomRight), isTrue, reason: 'row ${i + 1} bottom-right');
      if (i > 0) expect(rects[i].top, greaterThanOrEqualTo(rects[i - 1].bottom), reason: 'row ${i + 1} overlaps');
    }
    _expectTextRules(tester, size.height);
  });
}
