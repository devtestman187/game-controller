import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The opening sky and the stop countdown glow are private constants, so this lint reads their source.
// It checks that each one is the shared night navy (ToyLight.night) and that the old navies are gone.
const _openingScreen = 'lib/src/ui/opening_screen.dart';
const _countdownOverlay = 'lib/src/ui/stop_countdown_overlay.dart';

void main() {
  test('the opening sky is the one night navy, ToyLight.night', () {
    final source = File(_openingScreen).readAsStringSync();
    expect(source, contains('const _nightSky = ToyLight.night;'));
    expect(source, isNot(contains('0xFF211A55')));
  });

  test('the stop countdown glow is the one night navy, ToyLight.night', () {
    final source = File(_countdownOverlay).readAsStringSync();
    expect(source, contains('const _glowRgb = ToyLight.night;'));
    expect(source, isNot(contains('0xFF0E0926')));
  });
}
