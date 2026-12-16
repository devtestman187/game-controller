import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_test_util.dart';

/// Seven phone cars and one computer car, a few seconds into the race.
RallySim _midRace() {
  final slots = [for (var i = 1; i <= 7; i++) RallySlot('p$i', SlotKind.phone), const RallySlot('cpu1', SlotKind.cpu)];
  final sim = RallySim(track: RallyTrack.loopA, slots: slots);
  for (var i = 0; i < 250; i++) {
    sim.step(0.016, followAll(sim, skip: {'cpu1'}));
  }
  return sim;
}

ViewContext _ctx() => (
  roster: {for (var i = 1; i <= 7; i++) 'p$i': (number: i, name: 'Player $i')},
  playerId: null,
  wholeMatch: false,
  padRects: const <Rect>[],
  hudRects: const <Rect>[],
  pxPerMm: 1.0,
  characters: const {},
);

RallyCarView _car(
  String id, {
  int tier = 0,
  double boost = 0,
  double x = 3.5,
  double y = 2.5,
  double heading = 0.5,
  SlotKind kind = SlotKind.phone,
  int place = 1,
  bool? drifting,
}) => RallyCarView(
  id: id,
  x: x,
  y: y,
  heading: heading,
  speed: 3,
  driftTier: tier,
  boostRemaining: boost,
  progress: 1,
  lap: 0,
  place: place,
  kind: kind,
  drifting: drifting ?? tier > 0,
);

RallyFrame _frame(
  List<RallyCarView> cars, {
  double time = 10,
  RallyPhase phase = RallyPhase.racing,
  double count = 0,
}) =>
    RallyFrame.of(RallyView(track: RallyTrack.loopA, time: time, cars: cars, phase: phase, countdownRemaining: count));

Future<void> _pump(WidgetTester tester, Size size, RallyFrame frame) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_app(size, frame));
}

Widget _app(Size size, RallyFrame frame) => Directionality(
  textDirection: TextDirection.ltr,
  child: ToyLookScope(
    look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
    child: SizedBox.fromSize(
      size: size,
      child: Builder(builder: (context) => rallyModule.createViewer(const {}).build(context, frame, _ctx())),
    ),
  ),
);

List<RallyBoardPainter> _painters(WidgetTester tester) => [
  for (final p in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
    if (p.painter case final RallyBoardPainter board) board,
];

final class _OtherSnapshot implements GameSnapshot {
  @override
  Map<String, Object?> toJson() => const {};

  @override
  int? get timeLeftMs => null;

  @override
  int? coinsOf(String playerId) => null;

  @override
  int? placeOf(String playerId) => null;

  @override
  GameSnapshot lerpTo(GameSnapshot next, double t) => this;
}

void main() {
  test('the module is the rally, at the frame version 1', () {
    expect(rallyModule.id, 'rally');
    expect(rallyModule.snapshotVersion, 1);
    expect(rallyModule.createViewer(const {}), isA<RallyViewer>());
  });

  test('decode of an encoded frame gives the same frame back', () {
    final frame = RallyFrame.of(_midRace().view);
    final json = jsonDecode(jsonEncode(frame.toJson())) as Map<String, Object?>;
    expect(rallyModule.createViewer(const {}).decode(json), frame);
  });

  testWidgets('build with another game\'s snapshot throws an ArgumentError', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox.shrink();
        },
      ),
    );
    expect(() => const RallyViewer().build(context, _OtherSnapshot(), _ctx()), throwsA(isA<ArgumentError>()));
  });

  for (final size in const [Size(1280, 800), Size(1920, 1080)]) {
    testWidgets('the board draws a mid-race of 8 cars at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      await _pump(tester, size, RallyFrame.of(_midRace().view));
      expect(tester.takeException(), isNull);
      expect(find.text('Lap 1/5'), findsOneWidget);
      expect(find.byKey(const ValueKey('row-cpu1')), findsOneWidget);
      expect(find.text('Blue CPU'), findsOneWidget);
      expect(find.text('Player 3'), findsOneWidget);
      expect(_painters(tester), hasLength(1));
    });
  }

  testWidgets('skid marks fill across frames with a drifting car and stay bounded', (tester) async {
    const size = Size(1280, 800);
    final cars = [_car('a', tier: 1), _car('b', tier: 2, x: 5.5), _car('c', x: 7.5)];
    await _pump(tester, size, _frame(cars));
    expect(_painters(tester).single.skids, hasLength(2));
    await tester.pumpWidget(_app(size, _frame(cars, time: 10.1)));
    expect(_painters(tester).single.skids, hasLength(4));
    for (var i = 0; i < 100; i++) {
      await tester.pumpWidget(_app(size, _frame(cars, time: 11 + i * 0.1)));
    }
    expect(_painters(tester).single.skids, hasLength(rallyMaxSkids));
  });

  testWidgets('a car drifting at tier 0 leaves a skid; a car not drifting leaves none', (tester) async {
    const size = Size(1280, 800);
    final cars = [_car('a', drifting: true), _car('b', x: 5.5)];
    await _pump(tester, size, _frame(cars));
    expect(_painters(tester).single.skids, hasLength(1));
  });

  testWidgets('a double drift release shows its toast, which goes away, and the board disposes cleanly', (
    tester,
  ) async {
    const size = Size(1280, 800);
    await _pump(tester, size, _frame([_car('p1', tier: 2), _car('p2', x: 6.5, place: 2)]));
    expect(find.textContaining('double drift boost!'), findsNothing);
    await tester.pumpWidget(_app(size, _frame([_car('p1', boost: 1.5), _car('p2', x: 6.5, place: 2)], time: 10.1)));
    expect(find.text('Player 1: double drift boost!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('double drift boost!'), findsNothing);

    // A second toast, then the board goes away while it is still showing.
    await tester.pumpWidget(_app(size, _frame([_car('p1', tier: 2), _car('p2', x: 6.5, place: 2)], time: 20)));
    await tester.pumpWidget(_app(size, _frame([_car('p1', boost: 1.5), _car('p2', x: 6.5, place: 2)], time: 20.1)));
    expect(find.text('Player 1: double drift boost!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('the countdown shows its number, then Go! for a moment after the start', (tester) async {
    const size = Size(1280, 800);
    final cars = [_car('p1')];
    await _pump(tester, size, _frame(cars, time: 0, phase: RallyPhase.countdown, count: 2.4));
    expect(find.text('3'), findsOneWidget);
    await tester.pumpWidget(_app(size, _frame(cars, time: 0.1)));
    expect(find.text('Go!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Go!'), findsNothing);
  });
}
