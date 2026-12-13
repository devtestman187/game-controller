import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

/// The app's own readouts ([ViewContext.hudRects]) are not covered by the rally's HUD or toasts.
const _tv = Size(1920, 1080);

RallyCarView _car(String id, int place) => RallyCarView(
  id: id,
  x: 3.5,
  y: 2.5,
  heading: 0,
  speed: 0,
  driftTier: 0,
  boostRemaining: 0,
  progress: 0,
  lap: 0,
  place: place,
);

RallyView _view() => RallyView(track: RallyTrack.loopA, time: 65, cars: [for (var i = 1; i <= 4; i++) _car('c$i', i)]);

const _roster = {'c1': 'One', 'c2': 'Two', 'c3': 'Three', 'c4': 'Four'};

Future<void> _pumpHud(WidgetTester tester, List<Rect> rects) async {
  tester.view.physicalSize = _tv;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
        child: SizedBox.fromSize(
          size: _tv,
          child: Stack(
            children: [
              RallyHud(view: _view(), looks: const {}, roster: _roster, hudRects: rects),
              RallyToastLayer(
                hudRects: rects,
                toasts: const [
                  RallyToast(text: 'One finished!', color: Color(0xFFE03030), ttl: 2),
                  RallyToast(text: 'Last call!', color: Color(0xFF3060E0), ttl: 2),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Rect _pill(WidgetTester tester, String key) =>
    tester.getRect(find.ancestor(of: find.byKey(ValueKey(key)), matching: find.byType(Container)).first);

/// Every rect the HUD and toasts draw: the two pills, the four strip rows, the two toasts.
Map<String, Rect> _drawn(WidgetTester tester) => {
  'lap': _pill(tester, 'lap'),
  'time': _pill(tester, 'time'),
  for (var i = 1; i <= 4; i++) 'row-c$i': tester.getRect(find.byKey(ValueKey('row-c$i'))),
  for (var i = 0; i < 2; i++) 'toast-$i': tester.getRect(find.byKey(ValueKey('toast-$i'))),
};

void main() {
  const box = Rect.fromLTWH(0, 0, 1920, 1080);

  testWidgets('with no app readouts the pills sit at the corner and centre, as before', (tester) async {
    await _pumpHud(tester, const []);
    final d = _drawn(tester);
    expect(d['lap']!.topLeft, const Offset(21.6, 21.6));
    // The time pill centers on the whole screen width.
    expect(d['time']!.center.dx, closeTo(960, 0.5));
    expect(d['time']!.top, closeTo(21.6, 0.01));
    // The strip sits in the top right corner.
    expect(d['row-c1']!.top, closeTo(21.6, 0.01));
    expect(d['row-c1']!.right, closeTo(1920 - 21.6, 0.01));
    // The strip is 13.5% of the width: 259.2 px.
    expect(d['row-c1']!.width, closeTo(259.2, 0.01));
  });

  final cases = <String, List<Rect>>{
    'over the lap pill': [const Rect.fromLTWH(0, 0, 300, 100)],
    'over the time pill': [const Rect.fromLTWH(800, 0, 320, 100)],
    'over the places strip': [const Rect.fromLTWH(1500, 0, 420, 200)],
    'over the toasts': [const Rect.fromLTWH(560, 900, 800, 180)],
    'at every edge at once': [
      const Rect.fromLTWH(0, 0, 300, 100),
      const Rect.fromLTWH(800, 0, 320, 100),
      const Rect.fromLTWH(1500, 0, 420, 200),
      const Rect.fromLTWH(560, 900, 800, 180),
    ],
  };
  for (final entry in cases.entries) {
    testWidgets('the HUD and toasts stay clear of an app readout ${entry.key}', (tester) async {
      await _pumpHud(tester, entry.value);
      expect(tester.takeException(), isNull);
      for (final MapEntry(key: name, value: rect) in _drawn(tester).entries) {
        for (final avoid in entry.value) {
          expect(rect.overlaps(avoid), isFalse, reason: '$name $rect meets the readout $avoid');
        }
        expect(
          box.contains(rect.topLeft) && box.contains(rect.bottomRight),
          isTrue,
          reason: '$name $rect left the box',
        );
      }
    });
  }

  testWidgets('the viewer passes ViewContext.hudRects to its HUD', (tester) async {
    tester.view.physicalSize = _tv;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const readout = Rect.fromLTWH(0, 0, 300, 100);
    final ViewContext ctx = (
      roster: {for (var i = 1; i <= 4; i++) 'c$i': (number: i, name: 'P$i')},
      playerId: null,
      wholeMatch: false,
      padRects: const <Rect>[],
      hudRects: const [readout],
      pxPerMm: 1.0,
      characters: const {},
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ToyLookScope(
          look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
          child: SizedBox.fromSize(
            size: _tv,
            child: Builder(
              builder: (context) => rallyModule.createViewer(const {}).build(context, RallyFrame.of(_view()), ctx),
            ),
          ),
        ),
      ),
    );
    expect(_pill(tester, 'lap').overlaps(readout), isFalse);
  });
}
