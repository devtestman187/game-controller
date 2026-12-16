import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_light_record_support.dart' show demoView;

/// Slice S1 of the 32-heading job: the car sprites of one light at a time (a ref-counted source owned by RallyArt),
/// the board's hold on its latched light, and the per-race sprite-or-code latch. The loads here are driven by hand.

ui.Image _image() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 4, 4), ui.Paint());
  final picture = recorder.endRecording();
  final image = picture.toImageSync(4, 4);
  picture.dispose();
  return image;
}

/// The loads and frees of one [RallyCarLights], held by hand.
class _Rig {
  _Rig() {
    lights = RallyCarLights(
      load: (daylight) {
        loads.add(daylight);
        // At the moment a light starts decoding, no set of the other light may still be alive.
        aliveAtStart.add(sets.where((s) => !s.image.debugDisposed).length);
        final gate = Completer<RallySpriteSet>();
        gates.add(gate);
        return gate.future;
      },
      scheduleFree: frees.add,
    );
  }

  late final RallyCarLights lights;
  final loads = <bool>[];
  final aliveAtStart = <int>[];
  final gates = <Completer<RallySpriteSet>>[];
  final frees = <void Function()>[];
  final sets = <({ui.Image image})>[];

  /// Completes the [index]th load with a one-sprite set.
  Future<void> finish(int index) async {
    final image = _image();
    sets.add((image: image));
    gates[index].complete(
      RallySpriteSet(
        day: {'k': (image: image, anchor: ui.Offset.zero)},
        night: {'k': (image: image, anchor: ui.Offset.zero)},
        tilePx: 512,
      ),
    );
    await Future<void>.delayed(Duration.zero);
  }

  /// Runs the frees scheduled so far (the next frame).
  void frame() {
    final due = List.of(frees);
    frees.clear();
    for (final free in due) {
      free();
    }
  }

  RallyArt get art => RallyArt(
    scenery: RallySpriteSet(day: const {}, night: const {}, tilePx: 384),
    carLights: lights,
  );
}

RallyView _view(RallyPhase phase) {
  final base = demoView(1.5);
  return RallyView(track: base.track, time: 1.5, cars: base.cars, phase: phase);
}

Widget _app({required bool day, required RallyArt art, required Key boardKey, required RallyPhase phase}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(960, 540)),
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
        child: ToyBoardTime(
          time: day ? ToyTime.day : ToyTime.night,
          child: SizedBox.fromSize(
            size: const Size(960, 540),
            child: RallyArtScope(
              art: art,
              child: RallyBoard(
                key: boardKey,
                frame: RallyFrame.of(_view(phase)),
                context: (
                  roster: const {},
                  playerId: null,
                  wholeMatch: true,
                  padRects: const <Rect>[],
                  hudRects: const <Rect>[],
                  pxPerMm: 1.0,
                  characters: const {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

RallyArt? _painted(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((c) => c.painter)
    .whereType<RallyBoardPainter>()
    .first
    .art;

void main() {
  group('RallyCarLights', () {
    test('acquire decodes that light only; the handle has sprites once it arrives and says so', () async {
      final rig = _Rig();
      final handle = rig.lights.acquire(true);
      var told = 0;
      handle.addListener(() => told++);
      expect(rig.loads, [true]);
      expect(handle.sprites, isNull);
      await rig.finish(0);
      expect(handle.sprites, isNotNull);
      expect(told, 1);
    });

    test('the coming light decodes ahead only after the other light is released and its free has run', () async {
      final rig = _Rig();
      rig.lights.prefetch(true);
      final day = rig.lights.acquire(true);
      await rig.finish(0);
      rig.lights.prefetch(false);
      expect(rig.loads, [true], reason: 'a board holds day: night waits');
      day.release();
      expect(rig.loads, [true], reason: 'day is not freed until the next frame');
      rig.frame();
      expect(rig.loads, [true, false]);
      expect(rig.aliveAtStart, [0, 0], reason: 'the day set is disposed before night starts');
      expect(rig.sets.single.image.debugDisposed, isTrue);
    });

    test('a coming light with no board stays decoded; a light nobody holds or wants is freed', () async {
      final rig = _Rig();
      rig.lights.prefetch(true);
      await rig.finish(0);
      rig.frame();
      expect(rig.sets.single.image.debugDisposed, isFalse, reason: 'the coming light is kept');
      rig.lights.prefetch(false);
      rig.frame();
      expect(rig.sets.single.image.debugDisposed, isTrue);
      expect(rig.loads, [true, false]);
    });

    test('dispose frees what is decoded now and the handles read no sprites after it', () async {
      final rig = _Rig();
      final day = rig.lights.acquire(true);
      await rig.finish(0);
      final late = rig.lights.acquire(true); // same light: no second load
      expect(rig.loads, [true]);
      rig.lights.dispose();
      expect(rig.sets.single.image.debugDisposed, isTrue);
      expect(day.sprites, isNull);
      expect(late.sprites, isNull);
    });

    test('a failed decode leaves the handle without sprites and is not retried', () async {
      final lights = RallyCarLights(load: (_) async => throw StateError('no art'), scheduleFree: (_) {});
      final handle = lights.acquire(false);
      await Future<void>.delayed(Duration.zero);
      expect(handle.sprites, isNull);
      lights.acquire(false);
      await Future<void>.delayed(Duration.zero);
    });
  });

  group('the board and its car light', () {
    testWidgets('a board latched to day keeps its sprite cars after the coming light flips to night, through results', (
      tester,
    ) async {
      final rig = _Rig();
      rig.lights.prefetch(true);
      final art = rig.art;
      await tester.pumpWidget(_app(day: true, art: art, boardKey: const ValueKey(1), phase: RallyPhase.countdown));
      expect(rig.loads, [true]);
      expect(_painted(tester)!.cars, isNull, reason: 'not decoded yet: the code car');
      await tester.runAsync(() => rig.finish(0));
      await tester.pump();
      final day = _painted(tester)!.cars;
      expect(day, isNotNull);

      // The clock flips to night while this board is mounted.
      rig.lights.prefetch(false);
      for (final phase in [RallyPhase.countdown, RallyPhase.racing, RallyPhase.finished]) {
        await tester.pumpWidget(_app(day: false, art: art, boardKey: const ValueKey(1), phase: phase));
        rig.frame();
        expect(_painted(tester)!.cars, same(day), reason: 'the day board keeps the day cars in $phase');
      }
      expect(rig.loads, [true], reason: 'night waits for the day board');
    });

    testWidgets(
      'cars that arrive during the countdown are used; cars that arrive after it are not, until the next race',
      (tester) async {
        final rig = _Rig();
        rig.lights.prefetch(true);
        final art = rig.art;

        // Race 1: the cars land during the countdown.
        await tester.pumpWidget(_app(day: true, art: art, boardKey: const ValueKey(1), phase: RallyPhase.countdown));
        await tester.runAsync(() => rig.finish(0));
        await tester.pump();
        expect(_painted(tester)!.cars, isNotNull, reason: 'arrived in the countdown');
        await tester.pumpWidget(_app(day: true, art: art, boardKey: const ValueKey(1), phase: RallyPhase.racing));
        expect(_painted(tester)!.cars, isNotNull, reason: 'kept for the whole race');
        await tester.pumpWidget(const SizedBox());
        rig.frame();

        // A fresh source for race 2, whose cars land after the countdown.
        final slow = _Rig();
        slow.lights.prefetch(true);
        final slowArt = slow.art;
        await tester.pumpWidget(
          _app(day: true, art: slowArt, boardKey: const ValueKey(2), phase: RallyPhase.countdown),
        );
        expect(_painted(tester)!.cars, isNull);
        await tester.pumpWidget(_app(day: true, art: slowArt, boardKey: const ValueKey(2), phase: RallyPhase.racing));
        await tester.runAsync(() => slow.finish(0));
        await tester.pump();
        expect(_painted(tester)!.cars, isNull, reason: 'arrived after the countdown: code cars for the whole race');
        await tester.pumpWidget(_app(day: true, art: slowArt, boardKey: const ValueKey(2), phase: RallyPhase.finished));
        expect(_painted(tester)!.cars, isNull, reason: 'and through the results');

        // The next race (a new board) uses them.
        await tester.pumpWidget(
          _app(day: true, art: slowArt, boardKey: const ValueKey(3), phase: RallyPhase.countdown),
        );
        expect(_painted(tester)!.cars, isNotNull, reason: 'the next race has them');
        expect(slow.loads, [true], reason: 'decoded once');
      },
    );

    testWidgets('night-flip rematch: the night board mounts in the frame the day board unmounts; one light at a time', (
      tester,
    ) async {
      final rig = _Rig();
      rig.lights.prefetch(true);
      final art = rig.art;
      await tester.pumpWidget(_app(day: true, art: art, boardKey: const ValueKey(1), phase: RallyPhase.finished));
      await tester.pumpWidget(_app(day: true, art: art, boardKey: const ValueKey(2), phase: RallyPhase.countdown));
      await tester.runAsync(() => rig.finish(0));
      await tester.pump();
      expect(_painted(tester)!.cars, isNotNull);

      // The coming game is at night; the rematch swaps the board (new key) in the same frame.
      rig.lights.prefetch(false);
      await tester.pumpWidget(_app(day: false, art: art, boardKey: const ValueKey(3), phase: RallyPhase.countdown));
      expect(rig.loads, [true], reason: 'night does not start before the day free has run');
      rig.frame();
      expect(rig.loads, [true, false]);
      expect(rig.aliveAtStart, [0, 0], reason: 'the day set was gone when night began');
      expect(_painted(tester)!.cars, isNull, reason: 'night not arrived yet: code cars');
      await tester.runAsync(() => rig.finish(1));
      await tester.pump();
      expect(_painted(tester)!.cars, isNotNull, reason: 'the night board got its cars during the countdown');
    });
  });
}
