import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_light_record_support.dart';

/// The light record of the Rally board (lighting standard, L3-1): the draw calls of the tree shadows, items, cars,
/// scenery and scenery glow, and the byte digest of the rasterized board, at t = 0 and t = 2.5 s, at normal and low
/// detail. Each cell is compared with a fixture in test/fixtures/. A missing fixture is written from the code's record
/// and the test fails once with "fixture written"; check the file, then rerun.
///
/// Moving Rally onto the light kit must not change this record at normal settings.

Future<void> _cell(WidgetTester tester, String name, RallyDetail detail, double t) async {
  final lines = await tester.runAsync(() async {
    final view = demoView(t);
    final record = await recordLayers(view, detail: detail);
    final pools = detail == RallyDetail.normal ? RallyLightPools() : null;
    // The pool image is a decoded field: wait for it so the raster holds the pools.
    await pools?.update(rallyScenery(view.track));
    final painter = demoPainter(view, detail: detail, pools: pools);
    final raster = await rasterLine(painter);
    painter.pools?.dispose();
    return ['## $name detail=${detail.name} t=${fixed(t)}', ...record, raster];
  });
  expectFixture(name, lines!);
}

void main() {
  testWidgets(
    'normal detail at t = 0 matches its fixture',
    (tester) => _cell(tester, 'normal_t0', RallyDetail.normal, 0),
  );

  testWidgets(
    'normal detail at t = 2.5 s matches its fixture',
    (tester) => _cell(tester, 'normal_t2_5', RallyDetail.normal, 2.5),
  );

  testWidgets('low detail at t = 0 matches its fixture', (tester) => _cell(tester, 'low_t0', RallyDetail.low, 0));

  testWidgets(
    'low detail at t = 2.5 s matches its fixture',
    (tester) => _cell(tester, 'low_t2_5', RallyDetail.low, 2.5),
  );

  test(
    'the demo view holds every branch: a fast car, a slow car, three item kinds and more, the rabbit, a warning',
    () {
      final view = demoView(0);
      expect(view.cars.length, 8);
      expect(view.cars.any((c) => c.speed > 0.5), isTrue);
      expect(view.cars.any((c) => c.speed <= 0.5), isTrue);
      expect({for (final i in view.track.items) i.kind}, RallyItemKind.values.toSet());
      expect(view.rabbitActive, isTrue);
      expect(view.rabbitWarning, isTrue);
      expect(rallyScenery(view.track).any((s) => s.kind == RallySceneryKind.critter), isTrue);
      expect({for (final s in rallyScenery(view.track)) s.kind}, RallySceneryKind.values.toSet());
    },
  );

  test('rallySway holds its values (computed outside the code, from sin(2 pi t / period + 1.7 seed))', () {
    // period = 2.4 + 1.5 * fract((seed + 1) * 0.6180339887498949)
    final want = {
      (0, 0.0): 0.0,
      (0, 2.5): -0.9999604109778191,
      (1, 0.0): 0.9916648104524686,
      (1, 2.5): 0.9002284454691557,
      (5, 0.0): 0.7984871126234903,
      (5, 2.5): 0.453313831753426,
      (12, 0.0): 0.9997929001426692,
      (12, 2.5): 0.9946457988308833,
    };
    want.forEach((key, value) {
      expect(rallySway(key.$2, key.$1), closeTo(value, 1e-12), reason: 'seed ${key.$1} at t=${key.$2}');
    });
  });

  test('the four glow colors are pink, cyan, gold and violet', () {
    expect([for (final c in rallyGlowColors) c.toARGB32()], [0xFFFF7AC8, 0xFF7DF9FF, 0xFFFFE66D, 0xFFB388FF]);
  });

  group('firstDifferentLine', () {
    test('LF and CRLF text with the same lines is not a difference', () {
      expect(firstDifferentLine('a\nb\n', 'a\r\nb\r\n'), isNull);
    });

    test('a real difference is reported on its line', () {
      expect(firstDifferentLine('a\nb\n', 'a\r\nc\r\n'), contains('line 2'));
    });

    test('a fixture copied with CRLF endings still compares equal', () {
      final original = File(fixturePath('low_t0'));
      expect(original.existsSync(), isTrue, reason: 'the low_t0 fixture must exist (run the cell test first)');
      final text = original.readAsStringSync();
      final dir = Directory('build/probe')..createSync(recursive: true);
      final copy = File('${dir.path}/rally_light_record_crlf_copy.txt');
      copy.writeAsStringSync(text.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n'));
      final raw = copy.readAsBytesSync();
      expect(raw.contains(13), isTrue, reason: 'the copy must really hold CR bytes');
      expect(firstDifferentLine(copy.readAsStringSync(), text), isNull);
    });
  });
}
