import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/local_road_strip.dart';

import 'support/all_looks.dart';

/// The frame and scale of a landscape phone, and the width the strip gets in the shop panel, in frame px.
const _frame = Size(1200, 540);
const _scale = 0.667;
const _stripWidthPx = 276.0;

/// A road of 5 tiles and the Plaza.
const _roadLength = 6;

const _owner = Color(0xFFE53935);
const _token = Color(0xFF1E88E5);

Future<void> _pump(WidgetTester tester, HostLook look, {int built = 2, int token = 0, int planned = 0}) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  await pumpHostLook(
    tester,
    look,
    size: _frame,
    screen: HostFrameInfo(
      scale: _scale,
      frame: _frame,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: _stripWidthPx,
          child: LocalRoadStrip(
            builtTiles: built,
            roadLength: _roadLength,
            tokenIndex: token,
            plannedTiles: planned,
            ownerColor: _owner,
            tokenColor: _token,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder _cell(int i) => find.byKey(Key('localRoadCell-$i'));

void main() {
  testWidgets('the strip draws one cell per road tile, the Plaza last, under the localRoadStrip key', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look);
      expect(find.byKey(const Key('localRoadStrip')), findsOneWidget, reason: '$look');
      for (var i = 0; i < _roadLength; i++) {
        expect(_cell(i), findsOneWidget, reason: '$look cell $i');
      }
      expect(_cell(_roadLength), findsNothing, reason: '$look no cell past the Plaza');
      expect(find.text(ShopText.yourRoad), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$look');
    });
  });

  testWidgets('a built tile carries a stud in the owner color; an unbuilt tile and the Plaza do not', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, token: 5);
      bool hasStud(int i) => find
          .descendant(of: _cell(i), matching: find.byWidgetPredicate((w) => w is Container && _isDot(w, _owner)))
          .evaluate()
          .isNotEmpty;
      expect(hasStud(0), isTrue, reason: '$look');
      expect(hasStud(1), isTrue, reason: '$look');
      expect(hasStud(2), isFalse, reason: '$look unbuilt');
      expect(hasStud(5), isFalse, reason: '$look Plaza');
    });
  });

  testWidgets('the token stands on its cell only', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, built: 3, token: 1);
      bool hasToken(int i) => find
          .descendant(of: _cell(i), matching: find.byWidgetPredicate((w) => w is Container && _isDot(w, _token)))
          .evaluate()
          .isNotEmpty;
      expect(hasToken(1), isTrue, reason: '$look');
      expect([for (var i = 0; i < _roadLength; i++) hasToken(i)].where((on) => on), hasLength(1), reason: '$look');
    });
  });

  testWidgets('Free shows over the next built tile only; none when the next tile is unbuilt', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, built: 3, token: 1);
      expect(find.text(ShopText.roadFree), findsOneWidget, reason: '$look');
      final pill = tester.getCenter(find.byKey(const Key('localRoadFree')));
      expect((pill.dx - tester.getCenter(_cell(2)).dx).abs(), lessThan(_stripWidthPx / _roadLength), reason: '$look');
      expect(pill.dy, lessThan(tester.getTopLeft(_cell(2)).dy), reason: '$look above the tile');
      await _pump(tester, look, token: 1);
      expect(find.text(ShopText.roadFree), findsNothing, reason: '$look next tile unbuilt');
    });
  });

  testWidgets('a planned build shows "Up to here" over its last tile and none when nothing is planned', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, built: 1, planned: 2);
      expect(find.text(ShopText.roadUpToHere), findsOneWidget, reason: '$look');
      final pill = tester.getCenter(find.byKey(const Key('localRoadUpToHere')));
      expect((pill.dx - tester.getCenter(_cell(2)).dx).abs(), lessThan(_stripWidthPx / _roadLength), reason: '$look');
      await _pump(tester, look, built: 1);
      expect(find.text(ShopText.roadUpToHere), findsNothing, reason: '$look');
    });
  });

  testWidgets('a plan longer than the road stops before the Plaza', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, built: 4, planned: 9);
      final pill = tester.getCenter(find.byKey(const Key('localRoadUpToHere')));
      expect(
        pill.dx,
        lessThan(tester.getCenter(_cell(_roadLength - 1)).dx),
        reason: '$look over tile 4, not the Plaza',
      );
    });
  });

  testWidgets('every text is 12 real dp and the pills do not overflow', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, built: 1, planned: 2);
      await _pump(tester, look, built: 3, token: 1, planned: 1);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect((text.style?.fontSize ?? 0) * _scale, greaterThanOrEqualTo(12 - 1e-6), reason: '$look "${text.data}"');
      }
      expect(tester.takeException(), isNull, reason: '$look');
    });
  });
}

bool _isDot(Container c, Color color) {
  final d = c.decoration;
  return d is BoxDecoration && d.shape == BoxShape.circle && d.color == color;
}
