import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

// The literals below are the values the city art had before ToyLight existed (lightkit slice 2).
// Each one is written out here, not read from the code under test.
void main() {
  test('shadow violet is #3B3A8C at 35% alpha', () {
    expect(ToyLight.shadowViolet, const Color(0x593B3A8C));
  });

  test('lamp gold is the status gold #FFD23F', () {
    expect(ToyLight.lampGold, const Color(0xFFFFD23F));
  });

  test('the day flower set is pink, yellow, coral, white', () {
    expect(ToyLight.flowersDay, const [Color(0xFFFF5FA2), Color(0xFFFFD23F), Color(0xFFFF6B4A), Color(0xFFFFFFFF)]);
  });

  test('the night flower set is pink, cyan, gold, violet', () {
    expect(ToyLight.flowersNight, const [Color(0xFFFF7AC8), Color(0xFF7DF9FF), Color(0xFFFFE66D), Color(0xFFB388FF)]);
  });

  test('the night berry is pale pink', () {
    expect(ToyLight.berryNight, const Color(0xFFFFB3D9));
  });

  test('the channel clamp lowers 255 and 235 to 232, leaves 100 alone and keeps alpha', () {
    expect(toyLightChannelMax, 235);
    expect(toyLightHaloMax, 232);
    expect(toyLightClamp(const Color(0xFFFF64EB)), const Color(0xFFE864E8));
    expect(toyLightClamp(const Color(0x40FFFFFF)), const Color(0x40E8E8E8));
    expect(toyLightClamp(const Color(0x80646464)), const Color(0x80646464));
  });

  test('the one night navy is #121E4E, opaque', () {
    expect(ToyLight.night, const Color(0xFF121E4E));
  });

  test('the three night roles take the one night RGB and keep their alphas', () {
    expect(ToyLight.nightTint, const Color(0x80121E4E));
    expect(ToyLight.nightScrim, const Color(0x8C121E4E));
    expect(ToyLight.nightTreeShadow, const Color(0x8C121E4E));
    for (final role in [ToyLight.nightTint, ToyLight.nightScrim, ToyLight.nightTreeShadow]) {
      expect(role.toARGB32() & 0x00FFFFFF, ToyLight.night.toARGB32() & 0x00FFFFFF);
    }
    expect(ToyLight.nightTint.toARGB32() >> 24, 0x80);
    expect(ToyLight.nightScrim.toARGB32() >> 24, 0x8C);
    expect(ToyLight.nightTreeShadow.toARGB32() >> 24, 0x8C);
  });
}
