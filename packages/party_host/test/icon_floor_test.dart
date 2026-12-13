import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:rally_game/rally_game.dart' as rally;
import 'package:toy_look/toy_look.dart';

import 'support/readability_scenes.dart' show mountReadabilityScene;
import 'systest/systest_support.dart' show systestWidgets;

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

  // The Wind-Up Rally HUD: the bolt glyph in the places strip is at least the 2.5% icon floor (20 px at 1280x800, 27 px
  // at 1920x1080), written out as literals.
  for (final s in const [(size: Size(1280, 800), icon: 20.0), (size: Size(1920, 1080), icon: 27.0)]) {
    final name = '${s.size.width.toInt()}x${s.size.height.toInt()}';

    testWidgets('the rally HUD bolt glyph meets the icon floor at $name', (tester) async {
      tester.view.physicalSize = s.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final view = rally.RallyView(
        track: rally.RallyTrack.loopA,
        time: 10,
        cars: [
          for (var i = 1; i <= 3; i++)
            rally.RallyCarView(
              id: 'p$i',
              x: 3.5 + i,
              y: 2.5,
              heading: 0,
              speed: 1,
              driftTier: 0,
              boostRemaining: 0,
              progress: 1,
              lap: 0,
              place: i,
            ),
        ],
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ToyLookScope(
            look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
            child: SizedBox.fromSize(
              size: s.size,
              child: rally.RallyHud(view: view, looks: const {}, roster: const {'p1': 'Mia', 'p2': 'Leo', 'p3': 'Ava'}),
            ),
          ),
        ),
      );
      for (var i = 1; i <= 3; i++) {
        final bolt = tester.getSize(find.byKey(ValueKey('bolt-p$i')));
        expect(bolt.width, greaterThanOrEqualTo(s.icon), reason: 'bolt-p$i width');
        expect(bolt.height, greaterThanOrEqualTo(s.icon), reason: 'bolt-p$i height');
      }
    });
  }

  // The Wind-Up Rally results card: the bolt glyph in each row's value is at least the same icon floor.
  for (final s in const [(size: Size(1280, 800), icon: 20.0), (size: Size(1920, 1080), icon: 27.0)]) {
    final name = '${s.size.width.toInt()}x${s.size.height.toInt()}';

    systestWidgets('the rally results card bolt glyph meets the icon floor at $name', (tester) async {
      final finish = await mountReadabilityScene('rally-results', tester, s.size);
      final bolts = find.descendant(of: find.byKey(const Key('rallyResults')), matching: find.byIcon(Icons.bolt));
      expect(bolts, findsNWidgets(4));
      for (final bolt in bolts.evaluate()) {
        // Screen px: the host frame scales its layout, so the plain size is in frame px.
        final at = find.byElementPredicate((e) => e == bolt);
        final size = tester.getRect(at).size;
        expect(size.width, greaterThanOrEqualTo(s.icon), reason: 'bolt width');
        expect(size.height, greaterThanOrEqualTo(s.icon), reason: 'bolt height');
      }
      await finish();
      tester.takeException();
    });
  }

  test('the rally HUD pill ink on paper has 4.5:1 contrast', () {
    final look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
    expect(_contrast(look.colors.ink, look.colors.paper), greaterThanOrEqualTo(4.5));
  });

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
