import 'dart:math' as math;

import 'package:controller/src/ui/halves_mode_view.dart';
import 'package:controller/src/ui/pad_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show ToyLookScope;
import 'package:protocol/protocol.dart';

import 'support/pump_app.dart';
import 'support/readability_probe.dart';
import 'support/test_font.dart';

/// The wind-up rally's phone scene, measured at the phone readability sizes (batch 3, slice 3f): the halves layout (two big
/// buttons in the left thumb area) with the status pill, carrying the longest readout a rally car sends ("8th Lap 5/5 12")
/// and one drift tick at 0.42. The existing phone test (readability_test.dart) leaves game screens and the pill out; this
/// one covers them.
///
/// Measured: every drawn text by the readability probe (floors 14 px for player text, lines, clipping, overlaps), the
/// readout's contrast against the look's paper, one line that fits the pill with no ellipsis, and the tick mark's size
/// against the bar's.
const _readout = '8th Lap 5/5 12';
const _tick = 0.42;

const _sizes = <({Size device, String label})>[
  (device: Size(640, 360), label: '640x360'),
  (device: Size(844, 390), label: '844x390'),
];

/// A canvas that records the name of each call and draws nothing, so a test can count what a painter draws.
class _CallLog implements Canvas {
  final calls = <Symbol>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation.memberName);
    return null;
  }
}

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
      app.client.setStatus(StatusMessage(text: _readout, progress: _tick, ticks: const [_tick]));
      await settle(tester);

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

      // The four buttons the rally does not use are not drawn at all: no paper disc, no dashed edge.
      final faceArea = find.byKey(const Key('faceButtons'));
      final faces = tester
          .widgetList<CustomPaint>(find.descendant(of: faceArea, matching: find.byType(CustomPaint)))
          .map((c) => c.painter)
          .whereType<FaceButtonsPainter>()
          .toList();
      expect(faces, hasLength(1), reason: 'one face-button painter in the scene');
      expect(
        faces.single.hidden,
        containsAll([ControllerButton.a, ControllerButton.b, ControllerButton.x, ControllerButton.y]),
        reason: 'the rally hides its four face buttons',
      );
      final drawn = _CallLog();
      faces.single.paint(drawn, tester.getSize(faceArea));
      expect(drawn.calls, isEmpty, reason: 'hidden face buttons drew ${drawn.calls}');
      debugPrint(
        'MEASURE ${size.label} tick ${tick.width.toStringAsFixed(1)} x ${tick.height.toStringAsFixed(1)} px, '
        'bar ${bar.width.toStringAsFixed(1)} x ${bar.height.toStringAsFixed(1)} px',
      );
    });
  }
}
