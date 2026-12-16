import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_look_fonts.dart';
import 'rally_paint_recorder.dart';

/// The phone HUD of the follow view: the lap and place pills, the mini-map (its path budget, its dots, its
/// cache) and the places strip that only the whole-board view keeps.

RallyView _view() {
  final slots = [for (var i = 1; i <= 6; i++) RallySlot('p$i', SlotKind.phone)];
  return RallySim(track: RallyTrack.loopA, slots: slots).view;
}

ViewContext _ctx({required String? playerId, required bool wholeMatch}) => (
  roster: {for (var i = 1; i <= 6; i++) 'p$i': (number: i, name: 'Player $i')},
  playerId: playerId,
  wholeMatch: wholeMatch,
  padRects: const <Rect>[],
  hudRects: const <Rect>[],
  pxPerMm: 1.0,
  characters: const {},
);

Future<void> _pump(WidgetTester tester, Size size, ViewContext ctx) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
        child: SizedBox.fromSize(
          size: size,
          child: Builder(
            builder: (context) => rallyModule.createViewer(const {}).build(context, RallyFrame.of(_view()), ctx),
          ),
        ),
      ),
    ),
  );
}

List<RallyMiniDot> _dots(int n) => [
  for (var i = 0; i < n; i++)
    (tile: Offset(3.5 + i, 2.5 + i % 3), color: Color(0xFF3060E0 + i * 0x101010), own: i == 2),
];

void main() {
  setUpAll(loadLookFonts);

  group('ordinal', () {
    test('words the mockup shows: 1st, 2nd, 3rd, then th, and 11th to 13th', () {
      expect([for (var i = 1; i <= 6; i++) rallyOrdinal(i)], ['1st', '2nd', '3rd', '4th', '5th', '6th']);
      expect(
        [rallyOrdinal(11), rallyOrdinal(12), rallyOrdinal(13), rallyOrdinal(21)],
        ['11th', '12th', '13th', '21st'],
      );
    });
  });

  group('mini-map path budget', () {
    final track = RallyTrack.loopA;
    const side = Size(94, 94);

    test('the square and ribbon are drawn with at most 2 paths, once per size', () {
      final canvas = RecordingCanvas();
      paintRallyMiniMapBase(canvas, side, track, ink: const Color(0xFF202040), paper: const Color(0xFFFFF4D6));
      // ignore: avoid_print
      print('mini-map base: ${canvas.paths} paths, ${canvas.draws.length} draw calls');
      expect(canvas.paths, lessThanOrEqualTo(2));
      expect(canvas.paths, greaterThanOrEqualTo(1), reason: 'the ribbon is drawn');
    });

    test('8 live dots cost no paths and at most 2 circles each', () {
      final canvas = RecordingCanvas();
      paintRallyMiniMapDots(canvas, side, track, _dots(8), ink: const Color(0xFF202040));
      expect(canvas.paths, 0);
      expect(canvas.count(RecKind.circle), lessThanOrEqualTo(16));
    });

    test('every dot is at least 6 logical px across and the own car is larger, inside an ink ring', () {
      final canvas = RecordingCanvas();
      const ink = Color(0xFF202040);
      paintRallyMiniMapDots(canvas, side, track, _dots(6), ink: ink);
      final fills = canvas.draws.where((d) => d.kind == RecKind.circle && d.color != argb(ink)).toList();
      expect(fills, hasLength(6));
      for (final d in fills) {
        expect(d.bounds.width, greaterThanOrEqualTo(6));
      }
      final own = fills.firstWhere((d) => d.color == argb(const Color(0xFF3060E0 + 2 * 0x101010)));
      final others = fills.where((d) => d != own);
      for (final d in others) {
        expect(own.bounds.width, greaterThan(d.bounds.width));
      }
      final rings = canvas.draws.where((d) => d.kind == RecKind.circle && d.color == argb(ink));
      expect(rings.any((r) => r.bounds.contains(own.bounds.topLeft) && r.bounds.width > own.bounds.width), isTrue);
    });

    test('every dot lies inside the square', () {
      final canvas = RecordingCanvas();
      paintRallyMiniMapDots(canvas, side, track, _dots(8), ink: const Color(0xFF202040));
      for (final d in canvas.draws) {
        expect(
          Offset.zero & side,
          predicate<Rect>((r) => r.contains(d.bounds.topLeft) && r.contains(d.bounds.bottomRight)),
        );
      }
    });
  });

  testWidgets('the cached square is built once for a size and again only for another', (tester) async {
    final cache = RallyMiniMapCache();
    addTearDown(cache.dispose);
    const ink = Color(0xFF202040);
    const paper = Color(0xFFFFF4D6);
    final canvas = RecordingCanvas();
    for (var i = 0; i < 30; i++) {
      cache.paint(canvas, const Size(94, 94), RallyTrack.loopA, ink: ink, paper: paper);
    }
    expect(cache.builds, 1);
    cache.paint(canvas, const Size(100, 100), RallyTrack.loopA, ink: ink, paper: paper);
    expect(cache.builds, 2);
    expect(canvas.count(RecKind.image), 31);
  });

  group('phone HUD in the follow view', () {
    testWidgets('shows the lap and place pills and the mini-map, and hides the places strip and the clock', (
      tester,
    ) async {
      await _pump(tester, const Size(390, 844), _ctx(playerId: 'p1', wholeMatch: false));
      final view = _view();
      final own = view.cars.firstWhere((c) => c.id == 'p1');
      expect(tester.widget<Text>(find.byKey(const ValueKey('phone-lap'))).data, 'LAP 1/${view.laps}');
      expect(tester.widget<Text>(find.byKey(const ValueKey('phone-place'))).data, '${rallyOrdinal(own.place)} of 6');
      expect(find.byKey(const ValueKey('phone-minimap')), findsOneWidget);
      expect(find.byKey(const ValueKey('row-p1')), findsNothing, reason: 'the place pill replaces the strip');
      expect(find.byKey(const ValueKey('time')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('one race bar holds the LAP, the place chip, the bolt and the drift charge; the map is under it', (
      tester,
    ) async {
      await _pump(tester, const Size(390, 844), _ctx(playerId: 'p1', wholeMatch: false));
      final bar = tester.getRect(find.byKey(const ValueKey('phone-race-bar')));
      for (final key in ['phone-lap', 'phone-place-pill', 'phone-bolt', 'phone-bolts', 'statusProgress']) {
        final r = tester.getRect(find.byKey(ValueKey(key)));
        expect(bar.inflate(0.5).expandToInclude(r), bar.inflate(0.5), reason: '$key is inside the bar $bar');
      }
      final map = tester.getRect(find.byKey(const ValueKey('phone-minimap')));
      expect(map.top, greaterThanOrEqualTo(bar.bottom - 0.5), reason: 'the map is under the bar');
      expect(map.right, lessThanOrEqualTo(bar.right + 0.5), reason: 'the map is inside the bar width');
      expect(find.byKey(const ValueKey('phone-race-bar')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the race bar keeps today paper color, fully opaque', (tester) async {
      await _pump(tester, const Size(390, 844), _ctx(playerId: 'p1', wholeMatch: false));
      final look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
      final box = tester.widget<Container>(find.byKey(const ValueKey('phone-race-bar'))).decoration! as BoxDecoration;
      expect(box.color, look.colors.paper);
      expect(box.color!.a, 1.0);
    });

    testWidgets('the whole-board view keeps the places strip and no phone HUD', (tester) async {
      await _pump(tester, const Size(1280, 800), _ctx(playerId: 'p1', wholeMatch: true));
      expect(find.byKey(const ValueKey('row-p1')), findsOneWidget);
      expect(find.byKey(const ValueKey('phone-lap')), findsNothing);
      expect(find.byKey(const ValueKey('phone-minimap')), findsNothing);
    });

    testWidgets('a phone with no own car (a spectator) gets the whole-board view', (tester) async {
      await _pump(tester, const Size(390, 844), _ctx(playerId: null, wholeMatch: false));
      expect(find.byKey(const ValueKey('row-p1')), findsOneWidget);
      expect(find.byKey(const ValueKey('phone-lap')), findsNothing);
    });
  });
}
