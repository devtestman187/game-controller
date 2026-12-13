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

Future<void> _pump(WidgetTester tester, Size size) async {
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
                rallyModule.createViewer(const {}).build(context, RallyFrame.of(_eightCars()), _ctx()),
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
  for (final size in const [Size(1280, 800), Size(1920, 1080)]) {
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
