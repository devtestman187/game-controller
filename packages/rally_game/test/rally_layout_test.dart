import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';
import 'rally_test_util.dart';

/// The pills sit outside the road: no pill meets a road tile, and the whole road fits inside the
/// screen, at the two TV sizes with eight players. (The places strip rows move to the 5b-10 slice.)

RallyView _eightCars() {
  final slots = [for (var i = 1; i <= 8; i++) RallySlot('p$i', SlotKind.phone)];
  final sim = RallySim(track: RallyTrack.loopA, slots: slots);
  for (var i = 0; i < 250; i++) {
    sim.step(0.016, followAll(sim));
  }
  return sim.view;
}

ViewContext _ctx() => (
  roster: {for (var i = 1; i <= 8; i++) 'p$i': (number: i, name: 'Player $i')},
  playerId: null,
  wholeMatch: false,
  padRects: const <Rect>[],
  hudRects: const <Rect>[],
  pxPerMm: 1.0,
  characters: const {},
);

/// The eight cars still on the start grid (no step taken).
RallyView _gridView() {
  final slots = [for (var i = 1; i <= 8; i++) RallySlot('p$i', SlotKind.phone)];
  return RallySim(track: RallyTrack.loopA, slots: slots).view;
}

/// The screen rect (bounds of the diamond) of every road tile of the track, as the board projects them.
List<Rect> _roadTileRects(Size size) {
  final track = RallyTrack.loopA;
  final stage = rallyFitTrack(size, track);
  return [
    for (final t in track.roadCells)
      Rect.fromPoints(
        stage.project(t.x.toDouble(), t.y.toDouble()),
        stage.project(t.x + 1.0, t.y + 1.0),
      ).expandToInclude(
        Rect.fromPoints(stage.project(t.x + 1.0, t.y.toDouble()), stage.project(t.x.toDouble(), t.y + 1.0)),
      ),
  ];
}

/// The screen rect of every car on the grid, from what the car painter draws.
List<Rect> _gridCarRects(Size size) {
  final view = _gridView();
  final stage = rallyFitTrack(size, view.track);
  final rects = <Rect>[];
  for (final car in view.cars) {
    final canvas = RecordingCanvas();
    paintRallyCar(canvas, stage, car, const RallyCarLook(body: Color(0xFF8A8A8A)));
    rects.add(canvas.draws.map((d) => d.bounds).reduce((a, b) => a.expandToInclude(b)));
  }
  return rects;
}

Future<void> _pump(WidgetTester tester, Size size, {RallyView? view}) async {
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
          child: Builder(
            builder: (context) =>
                rallyModule.createViewer(const {}).build(context, RallyFrame.of(view ?? _eightCars()), _ctx()),
          ),
        ),
      ),
    ),
  );
}

/// The bounds of the road top the board painter draws (one ribbon path), in screen px.
List<Rect> _roadTiles(WidgetTester tester, Size size) {
  final paint = tester.widget<CustomPaint>(
    find.byWidgetPredicate((w) => w is CustomPaint && w.painter is RallyBoardPainter),
  );
  final canvas = RecordingCanvas();
  paint.painter!.paint(canvas, size);
  return [
    for (final d in canvas.draws)
      if (d.kind == RecKind.path && d.color == argb(CityDayPalette.road) && d.style == PaintingStyle.fill) d.bounds,
  ];
}

/// Every rect the HUD draws: two pills and eight strip rows.
Map<String, Rect> _hud(WidgetTester tester) => {
  'lap': tester.getRect(find.ancestor(of: find.byKey(const ValueKey('lap')), matching: find.byType(Container)).first),
  'time': tester.getRect(find.ancestor(of: find.byKey(const ValueKey('time')), matching: find.byType(Container)).first),
  for (var i = 1; i <= 8; i++) 'row-p$i': tester.getRect(find.byKey(ValueKey('row-p$i'))),
};

void main() {
  for (final size in const [Size(1280, 800), Size(1280, 720), Size(1920, 1080), Size(1024, 768), Size(1600, 720)]) {
    testWidgets(
      'the small places strip keeps off the road and the grid cars at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await _pump(tester, size, view: _gridView());
        // The ribbon's bounding box is the whole loop's box, whose empty top right corner is where the strip
        // may sit; what must stay clear is the road itself: every road tile's diamond, as a rect.
        final tiles = _roadTileRects(size);
        final cars = _gridCarRects(size);
        expect(cars, hasLength(8));
        for (var i = 1; i <= 8; i++) {
          final row = tester.getRect(find.byKey(ValueKey('row-p$i')));
          expect(row.width, lessThanOrEqualTo(size.width * 0.17), reason: 'row $i $row is too wide');
          expect(row.right, lessThanOrEqualTo(size.width), reason: 'row $i $row leaves the screen');
          for (final tile in tiles) {
            expect(row.overlaps(tile), isFalse, reason: 'row $i $row meets a road tile $tile');
          }
          for (final car in cars) {
            expect(row.overlaps(car), isFalse, reason: 'row $i $row covers a car $car');
          }
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('the time pill is centered on the screen at ${size.width.toInt()}x${size.height.toInt()}', (
      tester,
    ) async {
      await _pump(tester, size);
      final time = _hud(tester)['time']!;
      expect(time.center.dx, closeTo(size.width / 2, 1), reason: 'time pill $time');
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in const [Size(1280, 800), Size(1280, 720), Size(1920, 1080), Size(1024, 768), Size(1600, 720)]) {
    testWidgets('no HUD element meets the road at ${size.width.toInt()}x${size.height.toInt()} with 8 players', (
      tester,
    ) async {
      await _pump(tester, size);
      final tiles = _roadTiles(tester, size);
      expect(tiles, hasLength(1), reason: 'the road is one ribbon top, not one top per tile');
      final roadBox = tiles.reduce((a, b) => a.expandToInclude(b));
      final screen = Offset.zero & size;
      expect(screen.contains(roadBox.topLeft) && screen.contains(roadBox.bottomRight), isTrue, reason: 'road $roadBox');
      // The strip rows may overlap the map from 5b-9 on; 5b-10 shrinks them and tests they keep off
      // the road and the cars. Only the two pills are held clear of the road here.
      final hud = {
        for (final e in _hud(tester).entries)
          if (!e.key.startsWith('row-')) e.key: e.value,
      };
      expect(hud.length, 2);
      for (final MapEntry(key: name, value: rect) in hud.entries) {
        expect(rect.overlaps(roadBox), isFalse, reason: '$name $rect meets the road $roadBox');
        for (final tile in tiles) {
          expect(rect.overlaps(tile), isFalse, reason: '$name $rect meets a road tile $tile');
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}
