import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:toy_look/toy_look.dart';

// The icon floor in docs/kid-readability.md. Expected sizes are written out as literals.
// TV: face 4% and status icon 2.5% of screen height. Phone: face 28 px, status icon 18 px.
const _screens = <({Size size, double face, double icon})>[
  (size: Size(800, 360), face: 28, icon: 18),
  (size: Size(1280, 800), face: 32, icon: 20),
  (size: Size(1920, 1080), face: 43.2, icon: 27),
];

double _luminance(Color c) => c.computeLuminance();

double _contrast(Color a, Color b) {
  final hi = math.max(_luminance(a), _luminance(b));
  final lo = math.min(_luminance(a), _luminance(b));
  return (hi + 0.05) / (lo + 0.05);
}

Future<void> _pump(WidgetTester tester, Size screen, Widget child) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    ),
  );
}

void main() {
  for (final s in _screens) {
    final name = '${s.size.width.toInt()}x${s.size.height.toInt()}';

    test('floor functions at $name', () {
      expect(cityFaceMinSize(s.size), closeTo(s.face, 0.001));
      expect(cityIconMinSize(s.size), closeTo(s.icon, 0.001));
    });

    testWidgets('default face and every default icon meet the floor at $name', (tester) async {
      await _pump(
        tester,
        s.size,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CityFace(key: Key('face'), seat: 0, name: 'Ann'),
            for (final kind in CityStatusIconKind.values) CityStatusIcon(key: Key('icon-$kind'), kind: kind),
          ],
        ),
      );
      final face = tester.getSize(find.byKey(const Key('face')));
      expect(face.width, greaterThanOrEqualTo(s.face));
      expect(face.height, greaterThanOrEqualTo(s.face));
      for (final kind in CityStatusIconKind.values) {
        final icon = tester.getSize(find.byKey(Key('icon-$kind')));
        expect(icon.width, greaterThanOrEqualTo(s.icon), reason: '$kind');
        expect(icon.height, greaterThanOrEqualTo(s.icon), reason: '$kind');
      }
    });
  }

  test('there are five status icons', () {
    expect(CityStatusIconKind.values.map((k) => k.name).toSet(), {'star', 'hourglass', 'check', 'tile', 'bolt'});
  });

  test('every icon fill has 4.5:1 against its ink outline, and the ink against the paper', () {
    expect(_contrast(CityPalette.ink, CityPalette.paper), greaterThanOrEqualTo(4.5));
    for (final kind in CityStatusIconKind.values) {
      expect(_contrast(cityStatusIconFill(kind), CityPalette.ink), greaterThanOrEqualTo(4.5), reason: '$kind');
    }
  });
}
