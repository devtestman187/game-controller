import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/gate_banner.dart';
import 'package:party_host/src/ui/map_shop/map_shop_rail.dart';
import 'package:party_host/src/ui/map_shop/map_shop_round.dart';
import 'package:protocol/protocol.dart' show ChoiceCard;
import 'package:toy_look/toy_look.dart';

import 'support/all_looks.dart';

// The icon floor in docs/kid-readability.md, written out as literals.
// TV: face 4% and icon 2.5% of the screen height. Phone: face 28 px, icon 18 px.
const _screens = <({Size size, double face, double icon})>[
  (size: Size(800, 360), face: 28, icon: 18),
  (size: Size(1280, 800), face: 32, icon: 20),
  (size: Size(1920, 1080), face: 43.2, icon: 27),
];

/// The red of the closed-bridge mark: the city palette's red, as a literal (0xFFFF4D5E).
const _red = (r: 0xFF, g: 0x4D, b: 0x5E);

const _pickLabel = 'Mia picks a bridge to close!';
const _placedLabel = 'Bridge closed on Kim\'s road';

double _lum(Color c) => c.computeLuminance();

double _contrast(Color a, Color b) => (math.max(_lum(a), _lum(b)) + 0.05) / (math.min(_lum(a), _lum(b)) + 0.05);

/// The on-screen size of [finder]: the frame scales its children, so the local size is not enough.
Size _screenSize(WidgetTester tester, Finder finder) {
  final d = tester.getBottomRight(finder) - tester.getTopLeft(finder);
  return Size(d.dx, d.dy);
}

Future<int> _redPixels(WidgetTester tester, Widget icon) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(key: const Key('boundary'), child: icon),
      ),
    ),
  );
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('boundary')));
  final image = (await tester.runAsync(() => boundary.toImage()))!;
  final data = (await tester.runAsync(image.toByteData))!;
  var count = 0;
  for (var i = 0; i < data.lengthInBytes; i += 4) {
    if (data.getUint8(i) == _red.r && data.getUint8(i + 1) == _red.g && data.getUint8(i + 2) == _red.b) count++;
  }
  return count;
}

Future<void> _pumpBanner(WidgetTester tester, Size screen, Widget banner) => pumpHostLook(
  tester,
  HostLook.tv,
  size: screen,
  framed: true,
  screen: Material(
    type: MaterialType.transparency,
    child: Align(alignment: Alignment.bottomLeft, child: banner),
  ),
);

const _picking = GateIconBanner.picking(key: Key('gateBanner'), label: _pickLabel, seat: 0, name: 'Mia');
const _placed = GateIconBanner.placed(key: Key('gateBanner'), label: _placedLabel, seat: 2, name: 'Kim');

void main() {
  testWidgets('the pick banner shows the picker face, then an arrow, then the bridge, and no words', (tester) async {
    await _pumpBanner(tester, const Size(1920, 1080), _picking);
    final face = tester.widget<CityFace>(find.byKey(const Key('gateBannerFace')));
    expect(face.seat, 0);
    expect(face.name, 'Mia');
    expect(find.byKey(const Key('gateBannerArrow')), findsOneWidget);
    expect(find.byKey(const Key('gateBannerBridge')), findsOneWidget);
    final faceX = tester.getTopLeft(find.byKey(const Key('gateBannerFace'))).dx;
    final arrowX = tester.getTopLeft(find.byKey(const Key('gateBannerArrow'))).dx;
    final bridgeX = tester.getTopLeft(find.byKey(const Key('gateBannerBridge'))).dx;
    expect(faceX, lessThan(arrowX));
    expect(arrowX, lessThan(bridgeX));
    expect(find.descendant(of: find.byKey(const Key('gateBanner')), matching: find.byType(Text)), findsNothing);
    expect(find.text(_pickLabel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the names and the words stay in the semantics label', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpBanner(tester, const Size(1920, 1080), _picking);
    expect(find.bySemanticsLabel(_pickLabel), findsOneWidget);
    expect(find.bySemanticsLabel('Mia'), findsOneWidget);
    await _pumpBanner(tester, const Size(1920, 1080), _placed);
    expect(find.bySemanticsLabel(_placedLabel), findsOneWidget);
    expect(find.bySemanticsLabel('Kim'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the placed banner shows the closed bridge, then the target face, and no arrow', (tester) async {
    await _pumpBanner(tester, const Size(1920, 1080), _placed);
    final face = tester.widget<CityFace>(find.byKey(const Key('gateBannerFace')));
    expect(face.seat, 2);
    expect(face.name, 'Kim');
    expect(find.byKey(const Key('gateBannerArrow')), findsNothing);
    final bridgeX = tester.getTopLeft(find.byKey(const Key('gateBannerBridge'))).dx;
    final faceX = tester.getTopLeft(find.byKey(const Key('gateBannerFace'))).dx;
    expect(bridgeX, lessThan(faceX));
    expect(find.descendant(of: find.byKey(const Key('gateBanner')), matching: find.byType(Text)), findsNothing);
  });

  testWidgets('the bridge icon paints a red x and the arrow paints none', (tester) async {
    expect(await _redPixels(tester, const CityClosedBridgeIcon(size: 64)), greaterThan(40));
    expect(await _redPixels(tester, const CityArrowIcon(size: 64)), 0);
  });

  test('the x red has 4.5:1 against the ink outline', () {
    expect(_contrast(const Color(0xFFFF4D5E), const Color(0xFF1E1646)), greaterThanOrEqualTo(4.5));
    expect(_contrast(CityPalette.bad, CityPalette.ink), greaterThanOrEqualTo(4.5));
  });

  for (final s in _screens) {
    final name = '${s.size.width.toInt()}x${s.size.height.toInt()}';
    for (final placed in [false, true]) {
      testWidgets('the ${placed ? 'placed' : 'pick'} banner meets the floors and does not overflow at $name', (
        tester,
      ) async {
        await _pumpBanner(tester, s.size, placed ? _placed : _picking);
        final face = _screenSize(tester, find.byKey(const Key('gateBannerFace')));
        final bridge = _screenSize(tester, find.byKey(const Key('gateBannerBridge')));
        expect(face.width, greaterThanOrEqualTo(s.face - 0.01), reason: 'face $name');
        expect(face.height, greaterThanOrEqualTo(s.face - 0.01));
        expect(bridge.width, greaterThanOrEqualTo(s.icon - 0.01), reason: 'bridge $name');
        expect(bridge.height, greaterThanOrEqualTo(s.icon - 0.01));
        if (!placed) {
          final arrow = _screenSize(tester, find.byKey(const Key('gateBannerArrow')));
          expect(arrow.width, greaterThanOrEqualTo(s.icon - 0.01), reason: 'arrow $name');
          expect(arrow.height, greaterThanOrEqualTo(s.icon - 0.01));
        }
        final box = tester.getRect(find.byKey(const Key('gateBanner')));
        expect(box.right, lessThanOrEqualTo(s.size.width), reason: 'inside the screen at $name');
        expect(find.byKey(const Key('gateBannerX')), findsOneWidget, reason: 'the red x badge on the bridge at $name');
        expect(box.height, lessThan(s.size.height * 0.25), reason: 'a card, not a page, at $name');
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('the pick buttons show the rival face in place of the name', () {
    const cards = [ChoiceCard(id: 'gate:p2', title: 'Sam'), ChoiceCard(id: 'gate:p3', title: 'Kim')];
    const seats = {'p2': 1, 'p3': 2};

    Future<List<String>> pumpRail(WidgetTester tester, Size screen, {bool withSeats = true}) async {
      final picked = <String>[];
      await pumpHostLook(
        tester,
        HostLook.tv,
        size: screen,
        framed: true,
        screen: Material(
          type: MaterialType.transparency,
          child: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 140,
              height: 300,
              child: MapShopRail(
                round: MapShopRound(
                  cards: cards,
                  pickedId: null,
                  count: 1,
                  locked: false,
                  isPaused: false,
                  leftMs: () => 10000,
                ),
                shop: null,
                actions: MapShopActions(onPick: picked.add, onStep: (id, d) {}, onLock: () {}, onUndo: () {}),
                isMenuOpen: false,
                onDots: null,
                saveBonus: 2,
                seatOf: withSeats ? (id) => seats[id] : null,
              ),
            ),
          ),
        ),
      );
      return picked;
    }

    testWidgets('each button holds the rival face by seat, with no name text, and still picks', (tester) async {
      final handle = tester.ensureSemantics();
      final picked = await pumpRail(tester, const Size(1920, 1080));
      final sam = tester.widget<CityFace>(find.byKey(const Key('railFace-gate:p2')));
      final kim = tester.widget<CityFace>(find.byKey(const Key('railFace-gate:p3')));
      expect((sam.seat, sam.name), (1, 'Sam'));
      expect((kim.seat, kim.name), (2, 'Kim'));
      expect(find.text('Sam'), findsNothing);
      expect(find.text('Kim'), findsNothing);
      expect(find.bySemanticsLabel('Sam'), findsOneWidget);
      await tester.tap(find.byKey(const Key('railCard-gate:p3')));
      expect(picked, ['gate:p3']);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('without a seat the button keeps the name, as before', (tester) async {
      await pumpRail(tester, const Size(1920, 1080), withSeats: false);
      expect(find.text('Sam'), findsOneWidget);
      expect(find.byKey(const Key('railFace-gate:p2')), findsNothing);
    });

    for (final s in _screens) {
      testWidgets(
        'the rival face is at least ${s.face} px on a ${s.size.width.toInt()}x${s.size.height.toInt()} screen',
        (tester) async {
          await pumpRail(tester, s.size);
          final face = _screenSize(tester, find.byKey(const Key('railFace-gate:p2')));
          expect(face.width, greaterThanOrEqualTo(s.face - 0.01));
          expect(face.height, greaterThanOrEqualTo(s.face - 0.01));
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
