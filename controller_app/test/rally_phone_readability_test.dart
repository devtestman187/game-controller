import 'dart:math' as math;

import 'package:controller/src/ui/halves_mode_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show ToyLookScope;
import 'package:protocol/protocol.dart';

import 'support/pump_app.dart';
import 'support/readability_probe.dart';
import 'support/test_font.dart';

/// The wind-up rally's phone scene, measured at the phone readability sizes (batch 3, slice 3f): the halves layout (two big
/// buttons in the left thumb area) with the status pill, carrying the longest readout a rally car sends ("8th Lap 5/5" and a bolt badge of 12)
/// and one drift tick at 0.42. The existing phone test (readability_test.dart) leaves game screens and the pill out; this
/// one covers them.
///
/// Measured: every drawn text by the readability probe (floors 14 px for player text, lines, clipping, overlaps), the
/// readout's contrast against the look's paper, one line that fits the pill with no ellipsis, and the tick mark's size
/// against the bar's.
const _readout = '8th Lap 5/5';
const _bolts = 12;
const _tick = 0.42;
const _minBarPx = 10.0;

const _sizes = <({Size device, String label})>[
  (device: Size(640, 360), label: '640x360'),
  (device: Size(844, 390), label: '844x390'),
];

/// The WCAG 2 contrast ratio of [a] against [b], from 1 to 21.
double _contrast(Color a, Color b) {
  final first = _luminance(a);
  final second = _luminance(b);
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

double _luminance(Color colour) => 0.2126 * _linear(colour.r) + 0.7152 * _linear(colour.g) + 0.0722 * _linear(colour.b);

double _linear(double channel) =>
    channel <= 0.03928 ? channel / 12.92 : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  for (final size in _sizes) {
    testWidgets('rally phone scene at ${size.label}: floors, contrast, one-line readout, tick', (tester) async {
      final app = await pumpApp(tester, paired: true, screen: size.device);
      app.client.emit(connected);
      await settle(tester);
      // The rally's layout: the halves and the D-pad, and every button but Start hidden (the rally's own rule).
      app.client.setLayout(
        GameLayoutMessage(
          modes: const ['halves', 'dpad'],
          defaultMode: 'halves',
          hidden: {
            for (final b in ControllerButton.values)
              if (b != ControllerButton.start) b,
          },
        ),
      );
      // A status with no badge first: its panel is as wide as its text (as before the badge existed).
      app.client.setStatus(StatusMessage(text: _readout, progress: _tick, ticks: const [_tick]));
      await settle(tester);
      expect(find.byKey(const Key('statusBolt')), findsNothing, reason: 'no badge, no bolt');
      expect(find.byKey(const Key('statusBadgeCount')), findsNothing);
      final plain = tester.getSize(find.byKey(const Key('statusPanel')));
      expect(
        plain.width,
        closeTo(tester.getSize(find.byKey(const Key('statusText'))).width, 0.5),
        reason: 'a no-badge panel lays out as the text alone',
      );

      app.client.setStatus(
        StatusMessage(
          text: _readout,
          progress: _tick,
          ticks: const [_tick],
          badge: const StatusBadge(StatusIcon.bolt, _bolts),
        ),
      );
      await settle(tester);
      expect(tester.getSize(find.byKey(const Key('statusPanel'))).height, plain.height, reason: 'badge adds no height');

      expect(find.byType(HalvesModeView), findsOneWidget, reason: 'the halves layout is drawn');
      expect(find.byKey(const Key('halvesLeft')), findsOneWidget);
      expect(find.byKey(const Key('halvesRight')), findsOneWidget);

      // Texts: the probe's floors (14 px player text), at most 2 lines, nothing clipped or overlapping.
      final rows = probeReadability(tester, screen: 'rally-phone', size: size.label);
      final failing = [
        for (final r in rows)
          if (!r.passes) '${r.key} (${r.failure}, ${r.px} px)',
      ];
      expect(failing, isEmpty, reason: 'rows that fail the phone readability standard');

      // The readout itself: its size, its line count and whether it was ellipsized.
      final statusText = find.byKey(const Key('statusText'));
      expect(statusText, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(statusText);
      final row = rows.firstWhere((r) => r.text == _readout, orElse: () => throw TestFailure('readout row missing'));
      expect(row.px, greaterThanOrEqualTo(14), reason: 'readout drawn at ${row.px} px, floor 14');
      expect(paragraph.didExceedMaxLines, isFalse, reason: 'readout ellipsized or wrapped past one line');

      final style = tester.widget<Text>(statusText).style!;
      final look = ToyLookScope.of(tester.element(statusText));
      final ratio = _contrast(style.color!, look.colors.paper);
      expect(ratio, greaterThanOrEqualTo(4.5), reason: 'readout contrast ${ratio.toStringAsFixed(2)}:1, need 4.5:1');

      // The badge: a painted bolt (not a font glyph) and the count, the count at the text floor and contrast.
      final bolt = find.byKey(const Key('statusBolt'));
      expect(bolt, findsOneWidget, reason: 'the bolt is drawn');
      expect(find.descendant(of: bolt, matching: find.byType(CustomPaint)), findsWidgets);
      final boltSize = tester.getSize(bolt);
      expect(boltSize.height, greaterThanOrEqualTo(14), reason: 'bolt ${boltSize.height} px tall, need 14');
      final countFinder = find.byKey(const Key('statusBadgeCount'));
      expect(countFinder, findsOneWidget, reason: 'the count is drawn');
      expect(tester.widget<Text>(countFinder).data, '$_bolts');
      final countRow = rows.firstWhere(
        (r) => r.text == '$_bolts',
        orElse: () => throw TestFailure('count row missing'),
      );
      expect(countRow.px, greaterThanOrEqualTo(14), reason: 'count drawn at ${countRow.px} px, floor 14');
      final countRender = tester.renderObject<RenderParagraph>(countFinder);
      expect(countRender.didExceedMaxLines, isFalse, reason: 'count wrapped or ellipsized');
      final countRatio = _contrast(tester.widget<Text>(countFinder).style!.color!, look.colors.paper);
      expect(countRatio, greaterThanOrEqualTo(4.5), reason: 'count contrast ${countRatio.toStringAsFixed(2)}:1');
      final pillRect = tester.getRect(find.byKey(const Key('statusPill')));
      expect(pillRect.contains(tester.getRect(countFinder).bottomRight), isTrue, reason: 'count clipped by the pill');
      expect(pillRect.contains(tester.getRect(bolt).topLeft), isTrue, reason: 'bolt clipped by the pill');
      expect(tester.getRect(bolt).right, lessThanOrEqualTo(tester.getRect(countFinder).left + 0.5));
      expect(
        tester.getRect(statusText).right,
        lessThanOrEqualTo(tester.getRect(bolt).left + 0.5),
        reason: 'text first',
      );

      // Width: the readout's natural one-line width against the pill it sits in.
      final painter = TextPainter(
        text: TextSpan(text: _readout, style: style),
        textDirection: TextDirection.ltr,
        textScaler: paragraph.textScaler,
      )..layout();
      final textWidth = painter.width;
      final pillWidth = tester.getSize(find.byKey(const Key('statusPill'))).width;
      expect(paragraph.size.width + 0.5, greaterThanOrEqualTo(textWidth), reason: 'readout cut to fit the pill');
      expect(pillWidth, greaterThanOrEqualTo(textWidth), reason: 'pill narrower than the one-line readout');
      debugPrint(
        'MEASURE ${size.label} readout "$_readout" text ${textWidth.toStringAsFixed(1)} px, '
        'pill ${pillWidth.toStringAsFixed(1)} px, readout px ${row.px}, contrast ${ratio.toStringAsFixed(2)}:1',
      );

      // The tick: visible against the bar, at least 2 px wide and 6 px tall, taller than the bar.
      final bar = tester.getSize(find.byKey(const Key('statusProgress')));
      final ticks = find.byKey(const Key('statusTick'));
      expect(ticks, findsOneWidget);
      final tick = tester.getSize(ticks);
      expect(tick.width, greaterThanOrEqualTo(2), reason: 'tick ${tick.width} px wide, need 2');
      expect(tick.height, greaterThanOrEqualTo(6), reason: 'tick ${tick.height} px tall, need 6');
      expect(tick.height, greaterThan(bar.height), reason: 'tick stands over the bar');
      // The drift bar is a real bar, not a thin line: at least 10 px tall at the phone sizes (the readability floor).
      expect(bar.height, greaterThanOrEqualTo(_minBarPx), reason: 'drift bar ${bar.height} px tall, floor $_minBarPx');

      // The four buttons the rally does not use are not drawn at all, and their square is not even mounted (6H): no
      // paper disc, no dashed edge, no touch-absorbing area.
      expect(find.byKey(const Key('faceButtons')), findsNothing, reason: 'the rally hides its four face buttons');
      debugPrint(
        'MEASURE ${size.label} tick ${tick.width.toStringAsFixed(1)} x ${tick.height.toStringAsFixed(1)} px, '
        'bar ${bar.width.toStringAsFixed(1)} x ${bar.height.toStringAsFixed(1)} px',
      );
    });
  }
}
