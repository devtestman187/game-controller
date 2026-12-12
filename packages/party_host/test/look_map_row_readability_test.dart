import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import 'support/host_harness.dart';
import 'support/readability_probe.dart';

/// The words of the Map row (batch 4, slice 4a): the label and its three choices. The Night choice shares its word with
/// the palette's Night, so both copies are read.
const _mapRowWords = ['Map', 'Mix', 'Day', 'Night'];

/// WCAG relative luminance and contrast ratio, written out here (not read from the code under test).
double _channel(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
double _luminance(Color c) => 0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);
double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  // The age-6 standard (cityread-plan-2026-12-10): phone text at least 14 logical px, TV text at least 2.5 percent of the
  // screen's height; at most 2 lines; nothing clipped. The probe measures each of these; the floors are its own.
  final devices = [
    (name: 'phone', size: const Size(390, 844), tv: false),
    (name: 'TV', size: const Size(1280, 720), tv: true),
  ];
  for (final device in devices) {
    testWidgets('the Map row reads for a child on the ${device.name}', (tester) async {
      await pumpHost(
        tester,
        screen: const LookAndSoundScreen(),
        size: device.size,
        overrides: [toyTvProvider.overrideWithValue(device.tv)],
      );
      await tester.pump(const Duration(seconds: 1));

      final size = '${device.size.width.toInt()}x${device.size.height.toInt()}';
      final rows = probeReadability(tester, screen: device.name, size: size);
      for (final word in _mapRowWords) {
        final copies = rows.where((r) => r.text == word).toList();
        expect(copies, isNotEmpty, reason: '"$word" is drawn');
        for (final row in copies) {
          expect(row.passes, isTrue, reason: '"$word" on the ${device.name}: ${row.failure} at ${row.px} px');
          expect(row.px, greaterThanOrEqualTo(row.floor), reason: '"$word" size');
          expect(row.lines, lessThanOrEqualTo(maxLines), reason: '"$word" lines');
        }
      }
    });

    testWidgets('the Map row\'s ink reads on the card, at 4.5 to 1 or more, on the ${device.name}', (tester) async {
      await pumpHost(
        tester,
        screen: const LookAndSoundScreen(),
        size: device.size,
        overrides: [toyTvProvider.overrideWithValue(device.tv)],
      );
      await tester.pump(const Duration(seconds: 1));

      final paper = ToyLookScope.of(tester.element(find.text('Map'))).colors.paper;
      for (final word in _mapRowWords) {
        final paragraphs = tester.renderObjectList<RenderParagraph>(find.text(word));
        expect(paragraphs, isNotEmpty, reason: '"$word" is drawn');
        for (final paragraph in paragraphs) {
          final ink = paragraph.text.style?.color;
          expect(ink, isNotNull, reason: '"$word" has an ink colour');
          expect(_contrast(ink!, paper), greaterThanOrEqualTo(4.5), reason: '"$word" ink $ink on the card $paper');
        }
      }
    });
  }
}
