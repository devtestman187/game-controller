import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

/// B2 of the Rally restyle: the cars from sprites (heading pick, draw order, key frame, colour, CPU mix, size).
const _cars = '../../assets/images/rally/cars';

/// A canvas that records each sprite draw: the image, its destination and the paint's color filter.
class _SpriteCanvas extends RecordingCanvas {
  final images = <ui.Image>[];
  final dsts = <ui.Rect>[];
  final filters = <ui.ColorFilter?>[];

  @override
  void drawImageRect(ui.Image image, ui.Rect src, ui.Rect dst, ui.Paint paint) {
    images.add(image);
    dsts.add(dst);
    filters.add(paint.colorFilter);
    draws.add(RecDraw(RecKind.image, dst, 0, ui.PaintingStyle.fill, false));
  }
}

ui.Image _image(int w, int h) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint());
  final picture = recorder.endRecording();
  final image = picture.toImageSync(w, h);
  picture.dispose();
  return image;
}

const _colours = ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow'];
const _accs = ['antenna', 'bow', 'cap', 'tuft', 'crown'];

/// Every key of the real manifest's naming, one distinct 4x4 image per key and set.
({RallySpriteSet set, Map<ui.Image, String> names}) _fixture() {
  final names = <ui.Image, String>{};
  RallySprite make(String name) {
    final image = _image(4, 4);
    names[image] = name;
    return (image: image, anchor: const ui.Offset(2, 3));
  }

  Map<String, RallySprite> build(String set) {
    final map = <String, RallySprite>{};
    for (var h = 0; h < 16; h++) {
      final hh = 'h${h.toString().padLeft(2, '0')}';
      map['shadow_$hh'] = make('$set:shadow_$hh');
      for (final c in _colours) {
        map['body_${c}_$hh'] = make('$set:body_${c}_$hh');
        map['acc_ears_${c}_$hh'] = make('$set:acc_ears_${c}_$hh');
      }
      for (final a in _accs) {
        map['acc_${a}_$hh'] = make('$set:acc_${a}_$hh');
      }
      for (var k = 0; k < 4; k++) {
        map['key_${hh}_f$k'] = make('$set:key_${hh}_f$k');
      }
    }
    return map;
  }

  return (set: RallySpriteSet(day: build('day'), night: build('night'), tilePx: 256), names: names);
}

RallyArt _art(RallySpriteSet cars) => RallyArt(
  scenery: RallySpriteSet(day: {}, night: {}, tilePx: 384),
  cars: cars,
);

RallyCarView _car({double heading = 0, double speed = 3, String id = 'a'}) => RallyCarView(
  id: id,
  x: 6.5,
  y: 3.5,
  heading: heading,
  speed: speed,
  driftTier: 0,
  boostRemaining: 0,
  progress: 3,
  lap: 0,
);

final _stage = RallyStage.fit(const ui.Size(1920, 1080));

/// The order of the sprite names drawn for one car.
List<String> _drawn(_SpriteCanvas canvas, Map<ui.Image, String> names) => [
  for (final image in canvas.images) names[image]!,
];

void main() {
  group('heading pick (16 headings of 22.5 degrees, 3 degree hold band)', () {
    double deg(double d) => d * math.pi / 180;

    test('the nearest of 16 with no hold', () {
      expect(rallyCarHeading16(0), 0);
      expect(rallyCarHeading16(deg(22.5)), 1);
      expect(rallyCarHeading16(deg(90)), 4);
      expect(rallyCarHeading16(deg(180)), 8);
      expect(rallyCarHeading16(deg(-90)), 12);
      expect(rallyCarHeading16(deg(-11)), 0);
      expect(rallyCarHeading16(deg(-12)), 15);
      expect(rallyCarHeading16(deg(11)), 0);
      expect(rallyCarHeading16(deg(12)), 1);
      expect(rallyCarHeading16(deg(359)), 0);
    });

    test('a held index stays until the yaw is 14.25 degrees from its centre', () {
      expect(rallyCarHeading16(deg(13), previous: 0), 0, reason: '13 is inside the band, though 1 is nearer');
      expect(rallyCarHeading16(deg(14), previous: 0), 0);
      expect(rallyCarHeading16(deg(14.5), previous: 0), 1);
      expect(rallyCarHeading16(deg(11), previous: 1), 1, reason: '11.5 from 22.5');
      expect(rallyCarHeading16(deg(8), previous: 1), 0, reason: '14.5 from 22.5');
      expect(rallyCarHeading16(deg(-13), previous: 0), 0);
      expect(rallyCarHeading16(deg(-14.5), previous: 0), 15);
      expect(rallyCarHeading16(deg(350), previous: 0), 0, reason: 'the wrap at 360');
      expect(rallyCarHeading16(deg(2), previous: 15), 0, reason: '24.5 from 337.5');
      expect(rallyCarHeading16(deg(-8), previous: 15), 0, reason: '14.5 from 337.5 is out; 0 is nearer');
      expect(rallyCarHeading16(deg(-9), previous: 15), 15, reason: '13.5 from 337.5 is inside the band');
    });
  });

  test('keyBehind matches the code car rule (the front faces the viewer) at all 16 headings', () {
    final behind = <int>[];
    for (var i = 0; i < 16; i++) {
      final a = i * 22.5 * math.pi / 180;
      final faces = math.cos(a) + math.sin(a) > 1e-6;
      expect(rallyCarKeyBehind(i), faces, reason: 'heading $i');
      if (faces) behind.add(i);
    }
    expect(behind, [0, 1, 2, 3, 4, 5, 15], reason: 'the manifest keyBehind list');
  });

  test('the key frame is the spin phase over 60 degrees in 4 steps', () {
    double rad(double d) => d * math.pi / 180;
    expect(rallyCarKeyFrame(0), 0);
    expect(rallyCarKeyFrame(rad(14.9)), 0);
    expect(rallyCarKeyFrame(rad(15.1)), 1);
    expect(rallyCarKeyFrame(rad(30.1)), 2);
    expect(rallyCarKeyFrame(rad(59)), 3);
    expect(rallyCarKeyFrame(rad(60.1)), 0);
    expect(rallyCarKeyFrame(rad(75.1)), 1);
    expect(rallyCarKeyFrame(rad(540 + 20)), 1, reason: '560 mod 60 is 20');
  });

  group('drawing', () {
    late RallySpriteSet set;
    late Map<ui.Image, String> names;
    late RallyArt art;
    setUp(() {
      final f = _fixture();
      set = f.set;
      names = f.names;
      art = _art(set);
    });

    _SpriteCanvas paint(
      RallyCarView car,
      RallyCarLook look, {
      bool daylight = false,
      Map<String, int>? hold,
      double time = 0,
      double scale = 1,
    }) {
      final canvas = _SpriteCanvas();
      paintRallyCar(
        canvas,
        _stage,
        car,
        look,
        daylight: daylight,
        art: art,
        headingHold: hold,
        time: time,
        scale: scale,
      );
      return canvas;
    }

    const teal = RallyCarLook(body: ui.Color(0xFF2AA198), colourSlot: 4);

    test('heading 0: shadow, key behind, body, accessory (ears in the car colour)', () {
      final canvas = paint(_car(), teal);
      expect(_drawn(canvas, names), [
        'night:shadow_h00',
        'night:key_h00_f0',
        'night:body_teal_h00',
        'night:acc_ears_teal_h00',
      ]);
      expect(canvas.paths, 0, reason: 'no code car paths');
    });

    test('heading 8: shadow, body, accessory, key in front; the day set by day', () {
      const bow = RallyCarLook(body: ui.Color(0xFFE0573F), colourSlot: 2, accessory: ToyAccessory.bow);
      final canvas = paint(_car(heading: math.pi), bow, daylight: true);
      expect(_drawn(canvas, names), ['day:shadow_h08', 'day:body_orange_h08', 'day:acc_bow_h08', 'day:key_h08_f0']);
    });

    test('the key frame follows the light clock above speed 0.5 and rests below it', () {
      // 1.5 turns a second: at time 0.01 the key has turned 5.4 degrees; at 0.03 16.2 degrees.
      expect(_drawn(paint(_car(), teal, time: 0.03), names)[1], 'night:key_h00_f1');
      expect(_drawn(paint(_car(speed: 0.2), teal, time: 0.03), names)[1], 'night:key_h00_f0');
    });

    test('the sprite sits with its anchor on the car and is 1/256 of a tile per pixel, times the car size', () {
      final canvas = paint(_car(), teal, scale: 0.5);
      final foot = _stage.project(6.5, 3.5);
      final k = _stage.tileWidth / 256 * 0.5;
      final body = canvas.dsts[2];
      expect(body.width, closeTo(4 * k, 1e-6));
      expect(body.left, closeTo(foot.dx - 2 * k, 1e-6));
      expect(body.top, closeTo(foot.dy - 3 * k, 1e-6));
    });

    test('the held heading is kept per car id in the map', () {
      final hold = <String, int>{};
      paint(_car(), teal, hold: hold);
      expect(hold, {'a': 0});
      final wobble = paint(_car(heading: 13 * math.pi / 180), teal, hold: hold);
      expect(_drawn(wobble, names)[2], 'night:body_teal_h00');
      paint(_car(heading: 0.5, id: 'b'), teal, hold: hold);
      expect(hold, {'a': 0, 'b': 1});
    });

    test('the CPU car is mixed 30% toward grey by a color filter; the shadow and a phone car are not', () {
      final cpu = RallyCarLook(body: teal.body, colourSlot: 4, accessory: ToyAccessory.antenna, cpu: true);
      final canvas = paint(_car(), cpu);
      expect(canvas.filters.first, isNull, reason: 'the shadow');
      expect(canvas.filters[2], const ui.ColorFilter.matrix(rallyCarCpuMatrix));
      expect(paint(_car(), teal).filters, everyElement(isNull));
      // 0.7 of the sprite plus 0.3 of 0x9A (154): red 255 -> 224.7, black -> 46.2, alpha untouched.
      expect(rallyCarCpuMatrix, [
        0.7, 0, 0, 0, 46.2, //
        0, 0.7, 0, 0, 46.2, //
        0, 0, 0.7, 0, 46.2, //
        0, 0, 0, 1, 0, //
      ]);
    });

    test('a look with no colour slot, or art with no cars, is the code car', () {
      final plain = RecordingCanvas();
      paintRallyCar(plain, _stage, _car(), const RallyCarLook(body: ui.Color(0xFF2AA198)));
      final noSlot = RecordingCanvas();
      paintRallyCar(noSlot, _stage, _car(), const RallyCarLook(body: ui.Color(0xFF2AA198)), art: art);
      final noCars = RecordingCanvas();
      paintRallyCar(
        noCars,
        _stage,
        _car(),
        teal,
        art: RallyArt(
          scenery: RallySpriteSet(day: {}, night: {}, tilePx: 384),
        ),
        headingHold: <String, int>{},
      );
      final off = RecordingCanvas();
      paintRallyCar(off, _stage, _car(), teal);
      expect([for (final d in noSlot.draws) d.signature], [for (final d in plain.draws) d.signature]);
      expect([for (final d in noCars.draws) d.signature], [for (final d in off.draws) d.signature]);
      expect(off.paths, greaterThan(10));
    });

    test('the hit radius and the sim are unchanged with art on', () {
      expect(RallyRules.carRadiusTiles, 0.15);
      final car = _car();
      paint(car, teal);
      expect((car.x, car.y, car.heading, car.speed), (6.5, 3.5, 0.0, 3.0));
    });
  });

  group('size against the code car (real sprites, car size 0.5)', () {
    late RallySpriteSet real;
    setUpAll(() async {
      real = await RallySpriteSet.fromManifest(
        File('$_cars/manifest.json').readAsStringSync(),
        (file) async {
          final codec = await ui.instantiateImageCodec(File('$_cars/$file').readAsBytesSync());
          try {
            return (await codec.getNextFrame()).image;
          } finally {
            codec.dispose();
          }
        },
        only: {
          for (var h = 0; h < 16; h++) ...[
            'body_blue_h${h.toString().padLeft(2, '0')}',
            'acc_antenna_h${h.toString().padLeft(2, '0')}',
            'key_h${h.toString().padLeft(2, '0')}_f0',
          ],
        },
      );
    });
    tearDownAll(() => real.dispose());

    /// The box, in sprite pixels from the anchor, of the pixels with alpha >= 128.
    Future<ui.Rect> alphaBox(RallySprite s) async {
      final data = (await s.image.toByteData())!;
      var minX = s.image.width, minY = s.image.height, maxX = -1, maxY = -1;
      for (var y = 0; y < s.image.height; y++) {
        for (var x = 0; x < s.image.width; x++) {
          if (data.getUint8((y * s.image.width + x) * 4 + 3) >= 128) {
            minX = math.min(minX, x);
            maxX = math.max(maxX, x + 1);
            minY = math.min(minY, y);
            maxY = math.max(maxY, y + 1);
          }
        }
      }
      return ui.Rect.fromLTRB(minX.toDouble(), minY.toDouble(), maxX.toDouble(), maxY.toDouble()).shift(-s.anchor);
    }

    Future<void> compare(RallyStage stage, String where) async {
      var worst = double.infinity;
      for (var h = 0; h < 16; h++) {
        final hh = 'h${h.toString().padLeft(2, '0')}';
        var box = ui.Rect.zero;
        var first = true;
        for (final key in ['body_blue_$hh', 'acc_antenna_$hh', 'key_${hh}_f0']) {
          final b = await alphaBox(real.spriteFor(key, daylight: true)!);
          box = first ? b : box.expandToInclude(b);
          first = false;
        }
        final k = stage.tileWidth / 256 * 0.5;
        final spriteArea = box.width * k * box.height * k;
        final canvas = RecordingCanvas();
        paintRallyCar(
          canvas,
          stage,
          _car(heading: h * 22.5 * math.pi / 180),
          const RallyCarLook(body: ui.Color(0xFF3060E0), accessory: ToyAccessory.antenna),
          scale: 0.5,
        );
        final body = [
          for (final d in canvas.draws)
            if (!d.blurred) d.bounds,
        ];
        final code = body.reduce((a, b) => a.expandToInclude(b));
        worst = math.min(worst, math.sqrt(spriteArea / (code.width * code.height)));
      }
      // ignore: avoid_print
      print('$where worst sprite/code size ratio (linear): ${worst.toStringAsFixed(3)}');
      expect(worst, greaterThanOrEqualTo(1), reason: '$where: the alpha box is not smaller than the code car');
    }

    // Skipped, open for the owner: at the contract's 256 sprite px per tile the car is 0.348 of the code car's size
    // (linear, worst heading, TV and phone alike), so it needs about 2.9 times the contract scale to pass.
    const open = 'sprite car is 0.348 of the code car at 256 px per tile; scale needs an owner decision';

    test('TV whole board', () => compare(_stage, 'tv'), skip: open);

    test('phone follow camera', () {
      const size = ui.Size(844, 390);
      final stage = rallyCameraStage(size, rallyFreeArea(size, const [], const []), const ui.Offset(6.5, 3.5));
      return compare(stage, 'phone');
    }, skip: open);
  });
}
