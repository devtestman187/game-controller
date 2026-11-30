import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_hud_dial.dart';
import 'package:toy_look/toy_look.dart';

import '../support/all_looks.dart';
import '../support/pixels.dart';

/// The dial's sides under test, in logical px: the TV's dial and a smaller one, so the ring's size is checked
/// at more than one size.
const _dialSidePx = 360.0;
const _smallDialSidePx = 240.0;
const _sides = [_dialSidePx, _smallDialSidePx];

/// The ring's radius as a share of the dial's side: 54 stage units of a 180-unit diameter.
const _ringRadiusShare = 54 / 180;

/// The digits the dial shows, at a font size in logical px and the px per stage unit it is given.
const _digits = '14';
const _digitsPx = 24.0;
const _unitPx = 1.0;

/// The fractions under test: a half, empty, full, and two outside 0 to 1 that must clamp.
const _half = 0.5;
const _empty = 0.0;
const _full = 1.0;
const _belowZero = -0.5;
const _aboveOne = 1.5;

/// Angles in degrees, clockwise on the screen from 3 o'clock: the arc starts at 12 o'clock and runs clockwise.
const _quarterTurnDegrees = 90.0;
const _halfTurnDegrees = 180.0;
const _fullTurnDegrees = 360.0;
const _radiansPerDegree = math.pi / _halfTurnDegrees;

/// The probe spacing, in degrees.
const _probeStepDegrees = 15.0;

/// The arc's round caps reach 30 px past each end, about 16 degrees of the ring, so the half-ring probes stay
/// this far (two steps) clear of 12 and 6 o'clock.
const _capClearDegrees = 30.0;

/// The probes from [from] to [to] degrees, both included, each [_probeStepDegrees] apart.
List<double> _probes(double from, double to) => [for (var d = from; d <= to; d += _probeStepDegrees) d];

final _rightHalf = _probes(-_quarterTurnDegrees + _capClearDegrees, _quarterTurnDegrees - _capClearDegrees);
final _leftHalf = _probes(
  _quarterTurnDegrees + _capClearDegrees,
  _halfTurnDegrees + _quarterTurnDegrees - _capClearDegrees,
);
final _allAround = _probes(0, _fullTurnDegrees - _probeStepDegrees);

final _greenPx = argb(CityPalette.good);
final _trayPx = argb(CityPalette.tray);

/// The colour of the ring's centre line at [degrees] on a dial of [side] px, read from the rendered screen.
int _ringPx(Pixels pixels, double side, double degrees) {
  final radians = degrees * _radiansPerDegree;
  final radius = side * _ringRadiusShare;
  return pixels.at((side / 2 + radius * math.cos(radians)).round(), (side / 2 + radius * math.sin(radians)).round());
}

/// Mounts a dial of [side] px square, filled to [fraction], in [look].
Future<void> _pumpDial(WidgetTester tester, HostLook look, double side, double fraction) async {
  await pumpHostLook(
    tester,
    look,
    size: Size(side, side),
    screen: SizedBox.fromSize(
      size: Size(side, side),
      child: CityHudDial(
        fraction: fraction,
        digits: _digits,
        digitsPx: _digitsPx,
        unit: _unitPx,
        digitsKey: const Key('dial digits'),
      ),
    ),
  );
}

void main() {
  for (final side in _sides) {
    final px = side.toInt();

    testWidgets('$px px: at a half, the ring is green on its right half and tray on its left, in each look', (
      tester,
    ) async {
      await forEachLook(tester, (look) async {
        await _pumpDial(tester, look, side, _half);
        final pixels = await screenPixels(tester);
        for (final degrees in _rightHalf) {
          expect(_ringPx(pixels, side, degrees), _greenPx, reason: '$degrees degrees, ${look.name}');
        }
        for (final degrees in _leftHalf) {
          expect(_ringPx(pixels, side, degrees), _trayPx, reason: '$degrees degrees, ${look.name}');
        }
      });
    });

    testWidgets('$px px: at zero, no part of the ring is green, in each look', (tester) async {
      await forEachLook(tester, (look) async {
        await _pumpDial(tester, look, side, _empty);
        final pixels = await screenPixels(tester);
        for (final degrees in _allAround) {
          expect(_ringPx(pixels, side, degrees), _trayPx, reason: '$degrees degrees, ${look.name}');
        }
      });
    });

    testWidgets('$px px: at one, the whole ring is green, in each look', (tester) async {
      await forEachLook(tester, (look) async {
        await _pumpDial(tester, look, side, _full);
        final pixels = await screenPixels(tester);
        for (final degrees in _allAround) {
          expect(_ringPx(pixels, side, degrees), _greenPx, reason: '$degrees degrees, ${look.name}');
        }
      });
    });

    testWidgets('$px px: a fraction below zero draws as zero and above one as one, in each look', (tester) async {
      await forEachLook(tester, (look) async {
        await _pumpDial(tester, look, side, _belowZero);
        var pixels = await screenPixels(tester);
        for (final degrees in _allAround) {
          expect(_ringPx(pixels, side, degrees), _trayPx, reason: 'below zero, $degrees degrees, ${look.name}');
        }
        await _pumpDial(tester, look, side, _aboveOne);
        pixels = await screenPixels(tester);
        for (final degrees in _allAround) {
          expect(_ringPx(pixels, side, degrees), _greenPx, reason: 'above one, $degrees degrees, ${look.name}');
        }
      });
    });
  }
}
