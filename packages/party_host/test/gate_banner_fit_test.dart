import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/floored_style.dart';
import 'package:party_host/src/ui/gate_banner.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:toy_look/toy_look.dart';

import 'support/all_looks.dart';

/// A why line that is longer than the banner's text column in the tests below.
const _longWhy = 'Gate opens when everyone has picked a spot here';

/// A why line that fits one row of the same banner.
const _shortWhy = 'Pick a spot';

/// The width of the wide box a line is measured in before the test narrows the banner.
const _wideBox = 1000.0;

/// The width of the box the short-line banner is laid out in (its text column is this less the banner's padding).
const _shortBox = 400.0;

/// Mounts a one-row [GateBanner] with [why] in a box [width] wide, in [look], inside the host frame.
Future<void> _mount(WidgetTester tester, HostLook look, String why, double width) async {
  await pumpHostLook(
    tester,
    look,
    framed: true,
    screen: Center(
      child: SizedBox(
        width: width,
        child: GateBanner(headline: 'Mia picks', why: why, maxWhyLines: 1),
      ),
    ),
  );
}

/// The why line's floored style, as the banner builds it (the body type in the look's inkSoft color).
TextStyle _whyStyle(BuildContext context) {
  final colors = ToyLookScope.of(context).colors;
  return flooredStyle(context, ToyType.frame.body, colors.inkSoft);
}

/// The natural one-row width of [text] in [style], measured with the text scaler the banner sees.
double _naturalWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

void main() {
  testWidgets('FIX 4: a long one-row why shrinks to the e18f6aaf formula, above the TV floor', (tester) async {
    await forEachLook(tester, (look) async {
      // Measure the line at its natural width, then narrow the banner so the shrink lands halfway between the
      // floor and the style's size: above the floor, so the formula (not the floor) decides the size.
      await _mount(tester, look, _longWhy, _wideBox);
      final measured = tester.element(find.byType(GateBanner));
      final measuredStyle = _whyStyle(measured);
      final size = measuredStyle.fontSize!;
      final natural = _naturalWidth(measured, _longWhy, measuredStyle);
      final floor = HostFrameInfo.of(measured).frame.height * 0.025;
      final columnWidth = natural * ((floor + size) / 2) / size;
      await tester.pumpWidget(const SizedBox.shrink());
      await _mount(tester, look, _longWhy, columnWidth + 2 * ToySizes.space8);

      final element = tester.element(find.byType(GateBanner));
      final style = _whyStyle(element);
      expect(style.fontSize, size, reason: '$look same style');
      final narrowNatural = _naturalWidth(element, _longWhy, style);
      expect(narrowNatural, greaterThan(columnWidth), reason: '$look the line must need shrinking');
      // The e18f6aaf formula: shrink by the width ratio, never under the floor and never above the style's size.
      final expected = math.min(size, math.max(floor, size * columnWidth / narrowNatural));
      expect(expected, greaterThan(floor), reason: '$look the fitted size must sit above the floor');
      expect(expected, lessThan(size), reason: '$look the fitted size must be smaller than the style');
      final shown = tester.widget<Text>(find.text(_longWhy)).style!.fontSize!;
      expect(shown, closeTo(expected, 0.01), reason: '$look shrunk why size');
    });
  });

  testWidgets('FIX 5: a short one-row why that fits keeps the style\'s own floored size', (tester) async {
    await forEachLook(tester, (look) async {
      await _mount(tester, look, _shortWhy, _shortBox);
      final element = tester.element(find.byType(GateBanner));
      final style = _whyStyle(element);
      final natural = _naturalWidth(element, _shortWhy, style);
      expect(natural, lessThanOrEqualTo(_shortBox - 2 * ToySizes.space8), reason: '$look the line must fit');
      final shown = tester.widget<Text>(find.text(_shortWhy)).style!.fontSize!;
      expect(shown, style.fontSize, reason: '$look unchanged why size');
    });
  });
}
