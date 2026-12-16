import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

/// S2b: the six roof accessories of the clay car, with the Blender pictures as the reference for shape and place.
final _stage = RallyStage.fit(const Size(960, 540));

/// Fills each accessory adds to the car, by design: ears 2 + 2 inner, antenna stalk + ball, bow 2 lobes + knot,
/// cap dome + brim, crown band + 3 points, tuft 3 lumps. The ink outline stays one batched stroke.
const _extraPaths = {
  ToyAccessory.ears: 4,
  ToyAccessory.antenna: 2,
  ToyAccessory.bow: 3,
  ToyAccessory.cap: 2,
  ToyAccessory.crown: 4,
  ToyAccessory.tuft: 3,
};

RallyCarView _car(double heading) => RallyCarView(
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

RallyCarLook _look(ToyAccessory accessory) => RallyCarLook(body: const Color(0xFFE0573F), accessory: accessory);

RecordingCanvas _record(ToyAccessory accessory, {required double heading, required bool day}) {
  final canvas = RecordingCanvas();
  paintRallyCar(canvas, _stage, _car(heading), _look(accessory), daylight: day, clay: true);
  return canvas;
}

/// The car, enlarged and centered in [size], as the goldens and the pixel test draw it.
void _paintEnlarged(ui.Canvas canvas, Size size, ToyAccessory accessory, {required bool day}) {
  const zoom = 5.0;
  final car = _car(0.3);
  final at = _stage.project(car.x, car.y);
  canvas.drawRect(Offset.zero & size, ui.Paint()..color = day ? const Color(0xFFFCF8D2) : const Color(0xFF4C3A00));
  canvas.translate(size.width / 2 - at.dx * zoom, size.height * 0.72 - at.dy * zoom);
  canvas.scale(zoom);
  paintRallyCar(canvas, _stage, car, _look(accessory), daylight: day, clay: true);
}

class _CarPainter extends CustomPainter {
  _CarPainter(this.accessory, this.day);
  final ToyAccessory accessory;
  final bool day;

  @override
  void paint(Canvas canvas, Size size) => _paintEnlarged(canvas, size, accessory, day: day);

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

const _size = Size(300, 260);

Future<Uint8List> _pixels(ToyAccessory accessory, {required bool day}) async {
  final recorder = ui.PictureRecorder();
  _paintEnlarged(ui.Canvas(recorder), _size, accessory, day: day);
  final image = await recorder.endRecording().toImage(_size.width.toInt(), _size.height.toInt());
  final data = await image.toByteData();
  return data!.buffer.asUint8List();
}

/// Pixels that read as the cream of a paper ear tip: light, warm and not white.
int _creamPixels(Uint8List rgba) {
  var n = 0;
  for (var i = 0; i < rgba.length; i += 4) {
    final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
    if (r >= 225 && g >= 205 && b >= 150 && r - b >= 18 && r - b <= 110) n++;
  }
  return n;
}

void main() {
  group('budget with the biggest accessory', () {
    final headings = [for (var i = 0; i < 16; i++) i * math.pi / 8 + 0.2];

    test('day: at most 22 paths and 30 draws for every accessory at every heading', () {
      for (final acc in ToyAccessory.values) {
        for (final h in headings) {
          final c = _record(acc, heading: h, day: true);
          expect(c.paths, lessThanOrEqualTo(22), reason: '${acc.name} paths at $h');
          expect(c.draws.length, lessThanOrEqualTo(30), reason: '${acc.name} draws at $h');
        }
      }
    });

    // G5: the night ink band outside the rim is one more path (24 to 25, 32 to 33).
    test('night: at most 25 paths and 33 draws for every accessory at every heading', () {
      for (final acc in ToyAccessory.values) {
        for (final h in headings) {
          final c = _record(acc, heading: h, day: false);
          expect(c.paths, lessThanOrEqualTo(25), reason: '${acc.name} paths at $h');
          expect(c.draws.length, lessThanOrEqualTo(33), reason: '${acc.name} draws at $h');
        }
      }
    });

    test('each accessory adds its own fills: the path count differs by the designed amounts', () {
      for (final day in [true, false]) {
        for (final h in headings) {
          final antenna = _record(ToyAccessory.antenna, heading: h, day: day).paths;
          for (final acc in ToyAccessory.values) {
            expect(
              _record(acc, heading: h, day: day).paths - antenna,
              _extraPaths[acc]! - _extraPaths[ToyAccessory.antenna]!,
              reason: '${acc.name} vs antenna at $h day=$day',
            );
          }
        }
      }
    });

    test('low detail draws no accessory and stays at 12 paths', () {
      for (final acc in ToyAccessory.values) {
        final c = RecordingCanvas();
        paintRallyCar(c, _stage, _car(0.5), _look(acc), detail: RallyDetail.low, daylight: true, clay: true);
        expect(c.paths, lessThanOrEqualTo(12), reason: acc.name);
      }
    });
  });

  group('night ear tips', () {
    testWidgets('stay cream at night: more cream pixels with ears than with the tuft', (tester) async {
      final ears = await tester.runAsync(() => _pixels(ToyAccessory.ears, day: false));
      final tuft = await tester.runAsync(() => _pixels(ToyAccessory.tuft, day: false));
      expect(_creamPixels(ears!) - _creamPixels(tuft!), greaterThan(20));
    });
  });

  group('goldens', () {
    for (final acc in ToyAccessory.values) {
      for (final day in [true, false]) {
        final time = day ? 'day' : 'night';
        testWidgets('${acc.name} $time', (tester) async {
          tester.view.physicalSize = _size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          const key = Key('clay-accessory-boundary');
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: RepaintBoundary(
                key: key,
                child: SizedBox.fromSize(
                  size: _size,
                  child: CustomPaint(painter: _CarPainter(acc, day)),
                ),
              ),
            ),
          );
          await expectLater(find.byKey(key), matchesGoldenFile('goldens/rally_clay_car_${acc.name}_$time.png'));
        });
      }
    }
  });
}
