import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_road_patterns.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';

/// Ink rule: a pixel is "ink" when its luminance is below the mean luminance of its own image.
List<bool> _mask(Uint8List rgba) {
  final n = rgba.length ~/ 4;
  final lum = List<double>.generate(n, (i) => 0.299 * rgba[i * 4] + 0.587 * rgba[i * 4 + 1] + 0.114 * rgba[i * 4 + 2]);
  final mean = lum.reduce((a, b) => a + b) / n;
  return [for (final l in lum) l < mean];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in [40, 96]) {
    testWidgets('all 28 pattern pairs differ in at least 25% of mask pixels at $size', (tester) async {
      await tester.runAsync(() async {
        final patterns = CityRoadPatterns();
        final masks = <RoadPattern, List<bool>>{};
        for (final p in RoadPattern.values) {
          final image = patterns.tile(p, CityRoadTheme(0, p), size.toDouble());
          final data = await image.toByteData();
          masks[p] = _mask(data!.buffer.asUint8List());
        }
        var pairs = 0;
        var smallest = 1.0;
        for (var a = 0; a < 8; a++) {
          for (var b = a + 1; b < 8; b++) {
            final ma = masks[RoadPattern.values[a]]!;
            final mb = masks[RoadPattern.values[b]]!;
            var diff = 0;
            for (var i = 0; i < ma.length; i++) {
              if (ma[i] != mb[i]) diff++;
            }
            final frac = diff / ma.length;
            if (frac < smallest) smallest = frac;
            expect(frac, greaterThanOrEqualTo(0.25), reason: '${RoadPattern.values[a]} vs ${RoadPattern.values[b]}');
            pairs++;
          }
        }
        expect(pairs, 28);
        // ignore: avoid_print
        print('smallest mask difference at $size: $smallest');
        patterns.clear();
      });
    });
  }

  testWidgets('cache returns the same image, counts builds, sizes differ and are square ints', (tester) async {
    final patterns = CityRoadPatterns();
    const theme = CityRoadTheme(2, RoadPattern.hearts);
    final a = patterns.tile(RoadPattern.hearts, theme, 40);
    expect(patterns.builtCount, 1);
    final b = patterns.tile(RoadPattern.hearts, theme, 40);
    expect(identical(a, b), isTrue);
    expect(patterns.builtCount, 1);
    final c = patterns.tile(RoadPattern.hearts, theme, 96);
    expect(identical(a, c), isFalse);
    expect(patterns.builtCount, 2);
    final d = patterns.tile(RoadPattern.stars, theme, 40);
    expect(identical(a, d), isFalse);
    expect(patterns.builtCount, 3);
    // Another slot's colors make another image.
    patterns.tile(RoadPattern.hearts, const CityRoadTheme(3, RoadPattern.hearts), 40);
    expect(patterns.builtCount, 4);
    expect((a.width, a.height), (40, 40));
    expect((c.width, c.height), (96, 96));
    final e = patterns.tile(RoadPattern.dots, theme, 40.4);
    expect((e.width, e.height), (40, 40));
    // 40.4 rounds to the 40 key: the dots tile is new (new pattern) but a repeat call is cached.
    final before = patterns.builtCount;
    expect(identical(patterns.tile(RoadPattern.dots, theme, 40.0), e), isTrue);
    expect(patterns.builtCount, before);
    final shader = patterns.shaderFor(RoadPattern.hearts, theme, 40);
    expect(shader, isA<ui.ImageShader>());
    expect(patterns.builtCount, before);
    patterns.clear();
    expect(patterns.builtCount, 0);
  });
}
