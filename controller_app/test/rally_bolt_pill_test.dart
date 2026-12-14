import 'dart:math' as math;

import 'package:controller/src/gyro.dart';
import 'package:controller/src/layout.dart' show phonePxPerMm;
import 'package:controller/src/ui/joined_view.dart' show leftPadRects, rightPadRects;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' show ToyLook, ToyLookScope, ToyPalette;
import 'package:rally_game/rally_game.dart';

import 'support/readability_probe.dart';
import 'support/test_font.dart';

/// The race HUD's bolt pill (batch 7, slice 7-9): a third pill beside LAP and place with the painted bolt and the own car's
/// bolt count. Measured at two landscape phones (640x360 and 844x390) with the real pads of the halves layout, and at
/// 844x390 with no pads, the count at 999: the bolt and the count are drawn, nothing in the three pills is clipped or
/// ellipsized, the count meets the age-6 text floor (14 px) and 4.5:1 contrast, the count follows the car's bolts, and no
/// number shows without an own car. Each case also names the branch of RallyPhoneHud that drew the pills.
///
/// Branches: with the halves pads both landscape sizes take the stacked column (the free area is narrower than the box).
/// With no pads the free area is the whole box, so 844x390 takes the side-by-side Row.
const _sizes = <Size>[Size(640, 360), Size(844, 390)];

/// Which branch of RallyPhoneHud drew the pills.
enum _Branch { stacked, sideBySide }

/// The branch from rects only: stacked (the column) when the bolt pill's top is at or below the place pill's bottom;
/// side by side (the Row) when the bolt pill's left is at or right of the place pill's right and the tops are within 1 px.
_Branch _branchOf(WidgetTester tester) {
  final place = tester.getRect(find.byKey(const ValueKey('phone-place-pill')));
  final bolts = tester.getRect(find.byKey(const ValueKey('phone-bolts-pill')));
  if (bolts.top >= place.bottom - 0.5) return _Branch.stacked;
  if (bolts.left >= place.right - 0.5 && (bolts.top - place.top).abs() <= 1) return _Branch.sideBySide;
  throw TestFailure('the bolt pill $bolts is neither under nor beside the place pill $place');
}

double _luminance(Color c) {
  double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _contrast(Color a, Color b) {
  final hi = math.max(_luminance(a), _luminance(b));
  final lo = math.min(_luminance(a), _luminance(b));
  return (hi + 0.05) / (lo + 0.05);
}

RallyView _view({required int bolts}) {
  final slots = [for (var i = 1; i <= 6; i++) RallySlot('p$i', SlotKind.phone)];
  final base = RallySim(track: RallyTrack.loopA, slots: slots).view;
  final cars = [
    for (final c in base.cars)
      if (c.id != 'p3')
        c
      else
        RallyCarView(
          id: c.id,
          x: c.x,
          y: c.y,
          heading: c.heading,
          speed: c.speed,
          driftTier: c.driftTier,
          boostRemaining: c.boostRemaining,
          progress: c.progress,
          lap: c.lap,
          bolts: bolts,
          place: c.place,
        ),
  ];
  return RallyView(track: base.track, time: 12, cars: cars, laps: base.laps);
}

/// One bolt pill case: [halves] gives the real halves pads (false: no pads at all), and [branch] is the branch the
/// pills must take.
Future<void> _checkBoltPill(
  WidgetTester tester, {
  required Size size,
  required bool halves,
  required _Branch branch,
}) async {
  final label = '${size.width.toInt()}x${size.height.toInt()}';
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  // The host phone's race: in landscape the halves split to the two edges; the rally hides its face buttons.
  final split = size.width > size.height;
  final pads = halves ? leftPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, split: split) : const <Rect>[];
  final huds = halves
      ? rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, faceHidden: true, split: split)
      : const <Rect>[];
  ViewContext ctx(String? id) => (
    roster: {for (var i = 1; i <= 6; i++) 'p$i': (number: i, name: 'Player $i')},
    playerId: id,
    wholeMatch: false,
    padRects: pads,
    hudRects: huds,
    pxPerMm: phonePxPerMm,
    characters: const {},
  );
  Future<void> frame(RallyView view, {String? id = 'p3'}) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
        child: SizedBox.fromSize(
          size: size,
          child: Builder(
            builder: (context) => rallyModule.createViewer(const {}).build(context, RallyFrame.of(view), ctx(id)),
          ),
        ),
      ),
    ),
  );

  await frame(_view(bolts: 999));
  await tester.pump(const Duration(milliseconds: 50));

  // The bolt (painted) and the count.
  final pill = find.byKey(const ValueKey('phone-bolts-pill'));
  final bolt = find.byKey(const ValueKey('phone-bolt'));
  final count = find.byKey(const ValueKey('phone-bolts'));
  expect(pill, findsOneWidget, reason: 'the bolt pill is drawn');
  expect(bolt, findsOneWidget, reason: 'the bolt is drawn');
  expect(count, findsOneWidget, reason: 'the count is drawn');
  expect(_branchOf(tester), branch, reason: 'the pills at $label take the other branch of RallyPhoneHud');
  expect(tester.widget<Text>(count).data, '999');
  final painted = find.descendant(of: bolt, matching: find.byType(CustomPaint));
  expect(painted, findsWidgets);
  expect(
    tester.widgetList<CustomPaint>(painted).any((p) => p.painter.runtimeType.toString() == 'StatusBoltPainter'),
    isTrue,
    reason: 'the bolt is the status bolt path, not a font glyph',
  );
  expect(tester.getSize(bolt).height, greaterThanOrEqualTo(14), reason: 'bolt too small');

  // Every text: floors, lines, clipping by the probe.
  final rows = probeReadability(tester, screen: 'rally-bolt-pill', size: label);
  final failing = [
    for (final r in rows)
      if (!r.passes) '${r.key} (${r.failure}, ${r.px} px)',
  ];
  expect(failing, isEmpty, reason: 'texts that fail the phone readability standard');
  final countRow = rows.firstWhere((r) => r.text == '999', orElse: () => throw TestFailure('count row missing'));
  expect(countRow.px, greaterThanOrEqualTo(14), reason: 'count drawn at ${countRow.px} px, floor 14');
  expect(countRow.lines, 1);

  // Nothing clipped or ellipsized in the three pills: one line, the paragraph as wide as its text, the text in its pill.
  for (final (pillKey, textKey) in [
    ('phone-lap-pill', 'phone-lap'),
    ('phone-place-pill', 'phone-place'),
    ('phone-bolts-pill', 'phone-bolts'),
  ]) {
    final text = find.byKey(ValueKey(textKey));
    final render = tester.renderObject<RenderParagraph>(text);
    expect(render.didExceedMaxLines, isFalse, reason: '$textKey ellipsized or wrapped');
    final widget = tester.widget<Text>(text);
    final natural = TextPainter(
      text: TextSpan(text: widget.data, style: widget.style),
      textDirection: TextDirection.ltr,
      textScaler: render.textScaler,
    )..layout();
    expect(render.size.width + 0.5, greaterThanOrEqualTo(natural.width), reason: '$textKey cut to fit its pill');
    final pillRect = tester.getRect(find.byKey(ValueKey(pillKey)));
    expect(pillRect.inflate(0.5).contains(tester.getRect(text).topLeft), isTrue, reason: '$textKey clipped');
    expect(pillRect.inflate(0.5).contains(tester.getRect(text).bottomRight), isTrue, reason: '$textKey clipped');
  }
  final pillRect = tester.getRect(pill);
  expect(pillRect.inflate(0.5).contains(tester.getRect(bolt).topLeft), isTrue, reason: 'bolt clipped by its pill');
  expect(pillRect.inflate(0.5).contains(tester.getRect(bolt).bottomRight), isTrue, reason: 'bolt clipped');
  expect(tester.getRect(bolt).right, lessThanOrEqualTo(tester.getRect(count).left + 0.5), reason: 'bolt first');

  // On screen, clear of the pads and readouts and of the other pills.
  final screen = Offset.zero & size;
  final boxes = <String, Rect>{
    for (final k in ['phone-lap-pill', 'phone-place-pill', 'phone-bolts-pill', 'phone-minimap'])
      k: tester.getRect(find.byKey(ValueKey(k))),
  };
  for (final e in boxes.entries) {
    expect(
      screen.inflate(0.5).contains(e.value.topLeft) && screen.inflate(0.5).contains(e.value.bottomRight),
      isTrue,
      reason: '${e.key} ${e.value} leaves the screen',
    );
    for (final r in [...pads, ...huds]) {
      expect(e.value.overlaps(r), isFalse, reason: '${e.key} ${e.value} covers the pad or readout $r');
    }
  }
  final names = boxes.keys.toList();
  for (var i = 0; i < names.length; i++) {
    for (var j = i + 1; j < names.length; j++) {
      expect(boxes[names[i]]!.overlaps(boxes[names[j]]!), isFalse, reason: '${names[i]} covers ${names[j]}');
    }
  }

  // 4.5:1: the count against its own pill's fill.
  final fill = ((tester.widget<Container>(pill).decoration!) as BoxDecoration).color!;
  final ink = tester.widget<Text>(count).style!.color!;
  expect(_contrast(ink, fill), greaterThanOrEqualTo(4.5), reason: 'count contrast');

  // The count follows the car's bolts.
  for (final n in [0, 7, 42]) {
    await frame(_view(bolts: n));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<Text>(count).data, '$n', reason: 'the count follows own.bolts');
  }

  // No own car, no number.
  await frame(_view(bolts: 5), id: 'nobody');
  await tester.pump(const Duration(milliseconds: 50));
  expect(count, findsNothing);
  expect(bolt, findsNothing);
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(loadHostFonts);

  // The landscape phones with the halves pads: the stacked column at both sizes.
  for (final size in _sizes) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('the bolt pill at $label with halves pads: stacked column, bolt and 999 drawn, nothing clipped, floor, '
        'contrast, follows the count', (tester) {
      return _checkBoltPill(tester, size: size, halves: true, branch: _Branch.stacked);
    });
  }

  // The Row branch: with no pads the free area is the whole box, so the three pills sit side by side at 844x390.
  testWidgets('the bolt pill at 844x390 with no pads: side-by-side Row, bolt and 999 drawn, nothing clipped, floor, '
      'contrast, follows the count', (tester) {
    return _checkBoltPill(tester, size: const Size(844, 390), halves: false, branch: _Branch.sideBySide);
  });
}
