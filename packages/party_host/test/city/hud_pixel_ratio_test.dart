import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_hud.dart';
import 'package:party_host/src/ui/city_hud_info.dart';
import 'package:party_host/src/ui/host_frame.dart';

/// The least HUD font sizes in LOGICAL px (what the player sees): the digits, and every other text.
const _minDigitsPx = 24.0;
const _minTextPx = 12.0;

/// A landscape phone, in logical px, at the pixel ratios that matter: plain, and a 3x screen.
const _phone = Size(844, 390);
const _ratios = [1.0, 3.0];

/// HostFrame's 960x540 design frame.
const _designFrame = Size(960, 540);

Future<double> _fontLogicalPx(WidgetTester tester, double ratio, String key, {bool reveal = false}) async {
  tester.view.physicalSize = _phone * ratio;
  tester.view.devicePixelRatio = ratio;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final scale = math.min(_phone.width / _designFrame.width, _phone.height / _designFrame.height);
  final frame = Size(_phone.width / scale, _phone.height / scale);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: HostFrameInfo(
        scale: scale,
        frame: frame,
        child: SizedBox.fromSize(
          size: frame,
          child: CityHud(
            info: CityHudInfo(
              secondsLeft: 14,
              totalSeconds: 30,
              game: 2,
              games: 5,
              locked: 5,
              seats: 8,
              isReveal: reveal,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  // The frame is drawn scaled by [scale], so a text's size on screen is its font size times that.
  return (tester.widget<Text>(find.byKey(Key(key))).style?.fontSize ?? 0) * scale;
}

void main() {
  testWidgets('the phone HUD draws its digits at 24 logical px and its texts at 12 at pixel ratio 1 and 3', (
    tester,
  ) async {
    for (final ratio in _ratios) {
      final reason = 'ratio $ratio';
      expect(await _fontLogicalPx(tester, ratio, 'stopTimer'), greaterThanOrEqualTo(_minDigitsPx), reason: reason);
      for (final key in ['cityHudTitle', 'cityHudLocked', 'cityHudLegendBuilt', 'cityHudLegendUnbuilt']) {
        expect(await _fontLogicalPx(tester, ratio, key), greaterThanOrEqualTo(_minTextPx), reason: '$key $reason');
      }
    }
  });
}
