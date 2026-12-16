/// A new-look (sprite) car turning: frame by frame, the nose the player sees must follow the car's real heading, with no
/// lag and no 22.5 degree jumps. The trace turns a car one degree a frame through two full turns, each way. A recording
/// canvas checks that the sprite is really turned on screen about the right points.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:rally_game/src/view/rally_car_sprites.dart' show paintRallyCarSprites;
import 'package:toy_look/toy_look.dart' show ToyAccessory, ToyCharacter;

import 'rally_paint_recorder.dart';

/// The screen angle, in degrees, of a nose pointing along [yaw] radians in tile space.
double _screenDegrees(RallyStage stage, double yaw) {
  final d = stage.project(math.cos(yaw), math.sin(yaw)) - stage.project(0, 0);
  return math.atan2(d.dy, d.dx) * 180 / math.pi;
}

/// [a] minus [b] in degrees, folded into -180 to 180.
double _diff(double a, double b) {
  var d = (a - b) % 360;
  if (d > 180) d -= 360;
  return d;
}

double _rad(double degrees) => degrees * math.pi / 180;

/// The largest turn the sprite is ever given, in degrees: measured once over every yaw a car held on any heading can
/// have (32 headings and a 2 degree hold band, so up to 7.625 tile degrees from a heading's centre), on the 960 x 540
/// stage. The sweep test below prints the live value (14.99 when measured; 25.22 with 16 headings) and checks this
/// constant covers it.
const _turnBoundDegrees = 15.1;

/// A canvas that logs the save, translate, rotate, restore and image-draw calls in order.
class _LogCanvas extends RecordingCanvas {
  final log = <String>[];
  final turns = <double>[];
  int depth = 0;
  int minDepth = 0;

  @override
  void save() {
    super.save();
    depth++;
    log.add('save');
  }

  @override
  void restore() {
    super.restore();
    depth--;
    minDepth = math.min(minDepth, depth);
    log.add('restore');
  }

  @override
  void translate(double dx, double dy) {
    super.translate(dx, dy);
    log.add('translate ${dx.toStringAsFixed(3)} ${dy.toStringAsFixed(3)}');
  }

  @override
  void rotate(double radians) {
    turns.add(radians);
    log.add('rotate');
  }

  @override
  void drawImageRect(ui.Image image, ui.Rect src, ui.Rect dst, ui.Paint paint) => log.add('image');
}

ui.Image _image() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 4, 4), ui.Paint());
  final picture = recorder.endRecording();
  final image = picture.toImageSync(4, 4);
  picture.dispose();
  return image;
}

RallySpriteSet _set() {
  RallySprite make() => (image: _image(), anchor: const ui.Offset(2, 3));
  final map = <String, RallySprite>{};
  for (var h = 0; h < 16; h++) {
    final hh = 'h${h.toString().padLeft(2, '0')}';
    map['shadow_$hh'] = make();
    map['body_blue_$hh'] = make();
    map['acc_antenna_$hh'] = make();
    for (var k = 0; k < 4; k++) {
      map['key_${hh}_f$k'] = make();
    }
  }
  return RallySpriteSet(day: map, night: map, tilePx: 256);
}

RallyCarView _car([double heading = 0]) => RallyCarView(
  id: 'a',
  x: 6.5,
  y: 3.5,
  heading: heading,
  speed: 3,
  driftTier: 0,
  boostRemaining: 0,
  progress: 3,
  lap: 0,
);

void main() {
  final stage = RallyStage.fit(const ui.Size(960, 540));

  for (final headings in const [16, 32]) {
    for (final sense in const [1, -1]) {
      test(
        'a $headings-heading sprite car turning ${sense > 0 ? 'one way' : 'the other way'} shows its real heading every frame',
        () {
          int? held;
          double? lastDrawn;
          var worstLag = 0.0, worstJump = 0.0;
          for (var frame = 0; frame <= 720; frame++) {
            final yaw = sense * _rad(frame.toDouble());
            final index = rallyCarHeading(yaw, headings, previous: held);
            held = index;
            final drawn =
                _screenDegrees(stage, index * 2 * math.pi / headings) +
                rallyCarSpriteTurn(stage, yaw, index, headings) * 180 / math.pi;
            worstLag = math.max(worstLag, _diff(drawn, _screenDegrees(stage, yaw)).abs());
            if (lastDrawn != null) worstJump = math.max(worstJump, _diff(drawn, lastDrawn).abs());
            lastDrawn = drawn;
          }
          // ignore: avoid_print
          print(
            '$headings headings: worst lag ${worstLag.toStringAsFixed(2)} deg, worst one-frame jump ${worstJump.toStringAsFixed(2)} deg',
          );
          expect(worstLag, lessThan(1.0), reason: 'the drawn nose lags the real heading');
          expect(worstJump, lessThan(5.0), reason: 'the drawn nose jumps between headings');
        },
      );
    }
  }

  test(
    'the applied turn stays within the measured bound, over every held yaw and through a drift toggle (32 headings)',
    () {
      const headings = 32;
      const band = 180 / headings + 2.0;
      var worst = 0.0;
      for (var index = 0; index < headings; index++) {
        for (var offset = -band; offset <= band; offset += 0.05) {
          final turn = rallyCarSpriteTurn(stage, index * 2 * math.pi / headings + _rad(offset), index, headings);
          worst = math.max(worst, turn.abs() * 180 / math.pi);
        }
      }
      // ignore: avoid_print
      print('worst applied turn over all yaw ${worst.toStringAsFixed(2)} deg (bound $_turnBoundDegrees)');
      expect(worst, lessThanOrEqualTo(_turnBoundDegrees));

      // A turning car whose drift yaw offset (the painter adds it before the pick) comes and goes every 37 frames.
      for (final sense in const [1, -1]) {
        int? held;
        var worstTurn = 0.0;
        for (var frame = 0; frame <= 720; frame++) {
          final drift = (frame ~/ 37).isOdd ? sense * 12.0 : 0.0;
          final yaw = sense * _rad(frame.toDouble()) + _rad(drift);
          final index = rallyCarHeading(yaw, headings, previous: held);
          held = index;
          worstTurn = math.max(worstTurn, rallyCarSpriteTurn(stage, yaw, index, headings).abs() * 180 / math.pi);
        }
        expect(worstTurn, lessThanOrEqualTo(_turnBoundDegrees), reason: 'drift toggle, sense $sense');
      }
    },
  );

  test('the turn is the screen angle of the yaw minus that of the picked heading, folded', () {
    // A literal case: heading 0 points along +x in tile space; its screen angle is the stage's own.
    final along = stage.project(1, 0) - stage.project(0, 0);
    final turn = rallyCarSpriteTurn(stage, _rad(10), 0, 16);
    final real = stage.project(math.cos(_rad(10)), math.sin(_rad(10))) - stage.project(0, 0);
    expect(turn, closeTo(math.atan2(real.dy, real.dx) - math.atan2(along.dy, along.dx), 1e-9));
    expect(turn, greaterThan(0), reason: 'toward +y is clockwise on screen');
    expect(rallyCarSpriteTurn(stage, 0, 0, 16), 0);
    // Across the wrap: a yaw just below 360 on heading 0 turns the short way round.
    expect(rallyCarSpriteTurn(stage, _rad(355), 0, 16), lessThan(0));
    expect(rallyCarSpriteTurn(stage, _rad(5), 0, 16), greaterThan(0));
    // At 32 headings heading 1 points 11.25 degrees round, so a yaw of exactly that turns by nothing.
    expect(rallyCarSpriteTurn(stage, _rad(11.25), 1, 32), closeTo(0, 1e-9));
    expect(rallyCarSpriteTurn(stage, _rad(11.25), 1, 16), isNot(closeTo(0, 0.05)), reason: 'heading 1 of 16 is 22.5');
  });

  group('drawing', () {
    final set = _set();
    final art = RallyArt(
      scenery: RallySpriteSet(day: {}, night: {}, tilePx: 384),
      cars: set,
    );
    const look = RallyCarLook(
      body: ui.Color(0xFF3060E0),
      colourSlot: ToyCharacter.firstSlot,
      accessory: ToyAccessory.antenna,
    );

    test('the shadow turns about the ground point, the body about the raised point, balanced', () {
      final canvas = _LogCanvas();
      const lift = 0.3;
      final yaw = _rad(10);
      expect(
        paintRallyCarSprites(
          canvas,
          stage,
          set,
          _car(),
          yaw: yaw,
          colourSlot: ToyCharacter.firstSlot,
          accessory: ToyAccessory.antenna,
          cpu: false,
          keyAngle: 0,
          lift: lift,
          daylight: true,
          scale: 1,
        ),
        isTrue,
      );
      final ground = stage.project(6.5, 3.5);
      final raised = stage.project(6.5, 3.5, lift);
      expect(raised, isNot(ground), reason: 'the two pivots differ in this case');
      String t(double x, double y) => 'translate ${x.toStringAsFixed(3)} ${y.toStringAsFixed(3)}';
      expect(canvas.log, [
        'save',
        t(ground.dx, ground.dy),
        'rotate',
        t(-ground.dx, -ground.dy),
        'image', // the shadow
        'restore',
        'save',
        t(raised.dx, raised.dy),
        'rotate',
        t(-raised.dx, -raised.dy),
        'image', // the key (behind at heading 0)
        'image', // the body
        'image', // the accessory
        'restore',
      ]);
      final real = stage.project(math.cos(yaw), math.sin(yaw)) - stage.project(0, 0);
      final base = stage.project(1, 0) - stage.project(0, 0);
      final expected = math.atan2(real.dy, real.dx) - math.atan2(base.dy, base.dx);
      expect(canvas.turns, hasLength(2));
      expect(canvas.turns, everyElement(closeTo(expected, 1e-9)));
      expect(canvas.turns.first, closeTo(rallyCarSpriteTurn(stage, yaw, 0, 16), 1e-12));
      expect(canvas.depth, 0, reason: 'save and restore balance');
      expect(canvas.minDepth, 0, reason: 'never a restore without a save');
    });

    test('through the painter, a car at a heading turns by the leftover and a car on a heading does not', () {
      final turned = _LogCanvas();
      paintRallyCar(turned, stage, _car(_rad(100)), look, art: art, daylight: true);
      // 100 degrees is nearest heading 4 (90 degrees).
      expect(turned.turns.first, closeTo(rallyCarSpriteTurn(stage, _rad(100), 4, 16), 1e-12));
      expect(turned.turns.first.abs(), greaterThan(0.01));
      final square = _LogCanvas();
      paintRallyCar(square, stage, _car(math.pi / 2), look, art: art, daylight: true);
      expect(square.turns.first, closeTo(0, 1e-9));
      expect(square.depth, 0);
    });
  });
}
