import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/title/title_lamps.dart';
import 'package:party_host/src/title/title_sky.dart';

/// The title scene's pure parts (startseq slice 2): the T1 clouds and sun rays as functions of time, and the T2 lamp
/// order. Expected values are the spec's: 3-4 clouds, 40-60 s per crossing, 3-5 rays, an 8 s pulse, lamps lit nearest
/// the Plaza first over about 1 s.

const _stage = Size(1920, 1080);

void main() {
  group('clouds', () {
    test('3 or 4 clouds, the same list for the same time', () {
      final clouds = titleClouds(7.5, _stage);
      expect(clouds.length, inInclusiveRange(3, 4));
      expect(titleClouds(7.5, _stage), clouds);
    });

    test('stay within the stage plus one cloud width, with an alpha in range, for 200 s', () {
      for (var t = 0.0; t <= 200; t += 0.7) {
        for (final cloud in titleClouds(t, _stage)) {
          expect(cloud.center.dx, inInclusiveRange(-cloud.width, _stage.width + cloud.width), reason: 't=$t');
          expect(cloud.center.dy, inInclusiveRange(0, _stage.height), reason: 't=$t');
          expect(cloud.alpha, inInclusiveRange(0.05, 1.0), reason: 't=$t');
          expect(cloud.shadowAlpha, inInclusiveRange(0.0, 0.3), reason: 't=$t');
          expect(cloud.shadowOffset.dx, greaterThan(0), reason: 'the shadow falls to the right');
          expect(cloud.shadowOffset.dy, greaterThan(0), reason: 'and below');
        }
      }
    });

    test('move between t=0 and t=3', () {
      final before = titleClouds(0, _stage);
      final after = titleClouds(3, _stage);
      for (var i = 0; i < before.length; i++) {
        final moved = (after[i].center.dx - before[i].center.dx).abs();
        expect(moved, greaterThan(20), reason: 'cloud $i');
        expect(moved, lessThan(400), reason: 'cloud $i is slow');
      }
    });

    test('each crossing takes 40 to 60 s', () {
      final a = titleClouds(10, _stage);
      final b = titleClouds(11, _stage);
      for (var i = 0; i < a.length; i++) {
        final speed = (b[i].center.dx - a[i].center.dx); // px per second, unless the cloud wrapped this second
        if (speed < 0) continue;
        final crossing = (_stage.width + 2 * a[i].width) / speed;
        expect(crossing, inInclusiveRange(40, 60), reason: 'cloud $i');
      }
    });

    test('are small: none wider than an eighth of the stage, or taller than a twentieth of it', () {
      for (var t = 0.0; t <= 120; t += 5) {
        for (final cloud in titleClouds(t, _stage)) {
          expect(cloud.width, lessThanOrEqualTo(_stage.width / 8), reason: 't=$t');
          expect(cloud.height, lessThanOrEqualTo(_stage.height / 20), reason: 't=$t');
        }
      }
    });

    test('are white at about 0.85 alpha, and their shadow is a faint darkening', () {
      for (final cloud in titleClouds(5, _stage)) {
        expect(cloud.alpha, closeTo(0.85, 0.02));
        expect(cloud.shadowAlpha, inInclusiveRange(0.04, 0.14));
      }
    });

    test('at most one cloud overlaps the title band (28 to 52 percent of the height) at any 0.5 s step of 120 s', () {
      final top = 0.28 * _stage.height;
      final bottom = 0.52 * _stage.height;
      for (var t = 0.0; t <= 120; t += 0.5) {
        final inBand = titleClouds(t, _stage).where((c) {
          final onScreen = c.center.dx + c.width / 2 > 0 && c.center.dx - c.width / 2 < _stage.width;
          return onScreen && c.center.dy + c.height / 2 > top && c.center.dy - c.height / 2 < bottom;
        });
        expect(inBand.length, lessThanOrEqualTo(1), reason: 't=$t');
      }
    });

    test('are staggered: no two share a column at the start', () {
      final xs = titleClouds(0, _stage).map((c) => c.center.dx).toList()..sort();
      for (var i = 1; i < xs.length; i++) {
        expect(xs[i] - xs[i - 1], greaterThan(100));
      }
    });
  });

  group('sun rays', () {
    test('3 to 5 bands from the top-left corner, deterministic', () {
      final rays = titleRays(2.0, _stage);
      expect(rays.length, inInclusiveRange(3, 5));
      expect(titleRays(2.0, _stage), rays);
      for (final ray in rays) {
        expect(ray.angle, inExclusiveRange(0, math.pi / 2), reason: 'down and to the right');
        expect(ray.halfWidth, inExclusiveRange(0, 0.2));
      }
    });

    test('are faint: alpha in 0 to 0.2 at any time', () {
      for (var t = 0.0; t < 100; t += 0.37) {
        for (final ray in titleRays(t, _stage)) {
          expect(ray.alpha, inInclusiveRange(0.0, 0.2), reason: 't=$t');
        }
      }
    });

    test('pulse on an 8 s cycle and sweep a few degrees', () {
      final alphas = [for (var t = 0.0; t < 8; t += 0.25) titleRays(t, _stage).first.alpha];
      expect(alphas.reduce(math.max) - alphas.reduce(math.min), greaterThan(0.03));
      for (final t in [0.0, 1.3, 5.9]) {
        expect(titleRays(t + 8, _stage).first.alpha, closeTo(titleRays(t, _stage).first.alpha, 1e-9));
      }
      final angles = [for (var t = 0.0; t < 120; t += 1) titleRays(t, _stage).first.angle];
      final sweep = (angles.reduce(math.max) - angles.reduce(math.min)) * 180 / math.pi;
      expect(sweep, inInclusiveRange(1, 15), reason: 'degrees');
    });
  });

  test('the sky painter stays under 60 shapes and paints at 1920x1080 without error', () {
    expect(titleSkyShapeCount, lessThan(60));
    final time = ValueNotifier<double>(titleSkyStillT);
    final recorder = ui.PictureRecorder();
    TitleSkyPainter(time: time).paint(Canvas(recorder), _stage);
    recorder.endRecording().dispose();
  });

  test('probe: paint-time of 200 sky frames at 1920x1080 (printed, not asserted)', () {
    final time = ValueNotifier<double>(0);
    final painter = TitleSkyPainter(time: time);
    final times = <double>[];
    for (var i = 0; i < 200; i++) {
      time.value = i / 60.0;
      final watch = Stopwatch()..start();
      final recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), _stage);
      recorder.endRecording().dispose();
      watch.stop();
      times.add(watch.elapsedMicroseconds / 1000);
    }
    final mean = times.reduce((a, b) => a + b) / times.length;
    // ignore: avoid_print
    print(
      'sky paint (record only): mean ${mean.toStringAsFixed(3)} ms, worst ${times.reduce(math.max).toStringAsFixed(3)} ms',
    );
  });

  group('T2 lamp order', () {
    List<CityLampSpot> litAt(double t) {
      final lit = titleLampLit(t);
      return [
        for (final spot in cityLampSpots())
          if (lit(spot.roadId, spot.tileIndex) > 0) spot,
      ];
    }

    test('nothing is lit at the start, so every lamp gets its flare', () {
      expect(litAt(0), isEmpty);
    });

    test('at 0.3 s only lamps beside tile 4 (one tile from the Plaza) are lit', () {
      final lit = litAt(0.3);
      expect(lit, isNotEmpty);
      expect(lit.every((spot) => spot.tileIndex == 4), isTrue);
      expect(lit.length, lessThan(cityLampSpots().where((s) => s.tileIndex == 4).length + 1));
    });

    test('from 1.2 s all lamps are lit at full level', () {
      final lit = titleLampLit(1.2);
      for (final t in [1.2, 2.0, 60.0]) {
        final level = titleLampLit(t);
        for (final spot in cityLampSpots()) {
          expect(level(spot.roadId, spot.tileIndex), 1.0, reason: '${spot.roadId}:${spot.tileIndex} at $t');
        }
      }
      expect(lit(cityLampSpots().first.roadId, cityLampSpots().first.tileIndex), 1.0);
    });

    test('nearest first: a farther lamp is never lit before a nearer one; the count only grows', () {
      var previous = 0;
      for (var t = 0.0; t <= 1.3; t += 0.05) {
        final lit = litAt(t);
        expect(lit.length, greaterThanOrEqualTo(previous), reason: 't=$t');
        previous = lit.length;
        if (lit.any((spot) => spot.tileIndex == 0)) {
          expect(
            cityLampSpots().where((s) => s.tileIndex >= 2).every((s) => lit.contains(s)),
            isTrue,
            reason: 'a far lamp is lit at t=$t before every nearer one',
          );
        }
        if (lit.any((spot) => spot.tileIndex == 2)) {
          expect(
            cityLampSpots().where((s) => s.tileIndex == 4).every((s) => lit.contains(s)),
            isTrue,
            reason: 'a middle lamp is lit at t=$t before every nearest one',
          );
        }
      }
      expect(previous, cityLampSpots().length);
    });

    test('levels stay within 0 to 1', () {
      for (var t = 0.0; t <= 2; t += 0.1) {
        final level = titleLampLit(t);
        for (final spot in cityLampSpots()) {
          expect(level(spot.roadId, spot.tileIndex), inInclusiveRange(0.0, 1.0));
        }
      }
    });
  });
}
