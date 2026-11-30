import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/local_road_strip.dart';
import 'package:party_host/src/ui/local_shop_card.dart';
import 'package:party_host/src/ui/local_shop_panel.dart';
import 'package:protocol/protocol.dart';

import 'support/all_looks.dart';
import 'support/toy_fonts.dart';

/// The frames the panel is drawn in, with the scale their HostFrame gives (owner, Nov 28).
const _frames = <({Size frame, double scale})>[
  (frame: Size(1200, 540), scale: 0.667),
  (frame: Size(960, 600), scale: 1.333),
  (frame: Size(960, 540), scale: 2.0),
  (frame: Size(960, 540), scale: 0.667),
];

/// The width a panel gets beside the map, in frame px.
const _panelWidthPx = 300.0;

/// The body height the panel gets, in frame px: the 540 px frame less the header and footer.
const _panelHeightPx = 420.0;

/// A panel height under localShopCompactHeightPx, so the panel is compact.
const _shortPanelHeightPx = 280.0;

/// The panel beside the map on a landscape phone, in frame px (both phone frames are at scale 0.667: 262 real px high is 393 frame px; the panel is 300 frame px wide).
const _phonePanelSizes = <Size>[Size(300, 393), Size(300, 393)];

/// The frames of the landscape phone: 640x360 (a 960x540 frame) and the 800x360 phone host (a 1200x540 frame).
const _phoneFrames = <({Size frame, double scale})>[
  (frame: Size(960, 540), scale: 0.667),
  (frame: Size(1200, 540), scale: 0.667),
];

/// The most cards a stop offers (maxCards).
const _maxCards = 6;

/// How far under a real-dp floor a measured size may fall: float rounding only, never a real dp.
const _toleranceDp = 1e-6;

const _minTapDp = 48.0;
const _minTextDp = 12.0;

/// A Build card (counted, up to 3), a Save card, a disabled Roadworks card and more, [count] in all.
List<ChoiceCard> _cards(int count) => [
  const ChoiceCard(id: 'build', title: 'Build', detail: 'One tile', cost: 3, maxCount: 3),
  const ChoiceCard(id: 'save', title: 'Save +2', detail: 'Keep Bolts'),
  const ChoiceCard(id: 'road', title: 'Roadworks', enabled: false),
  for (var i = 3; i < count; i++) ChoiceCard(id: 'extra$i', title: 'Extra $i', cost: 1),
].take(count).toList();

class _Calls {
  final List<(String, int)> picks = [];
  int locks = 0;
  int changes = 0;
}

Future<_Calls> _pump(
  WidgetTester tester,
  HostLook look,
  ({Size frame, double scale}) f, {
  List<ChoiceCard>? cards,
  String? pickedId,
  int pickedCount = 1,
  bool locked = false,
  int? bolts,
  int? tilesLeft,
  Widget? road,
  double panelHeightPx = _panelHeightPx,
  double panelWidthPx = _panelWidthPx,
}) async {
  final calls = _Calls();
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  final screen = HostFrameInfo(
    scale: f.scale,
    frame: f.frame,
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: panelWidthPx,
        height: panelHeightPx,
        child: LocalShopPanel(
          bolts: bolts,
          tilesLeft: tilesLeft,
          road: road,
          cards: cards ?? _cards(3),
          pickedId: pickedId,
          pickedCount: pickedCount,
          locked: locked,
          onPick: (id, n) => calls.picks.add((id, n)),
          onLock: () => calls.locks++,
          onChange: () => calls.changes++,
        ),
      ),
    ),
  );
  await pumpHostLook(tester, look, screen: screen, size: f.frame);
  await tester.pump();
  return calls;
}

/// Whether the card with [id] announces itself as selected: one of its Semantics widgets sets `selected`.
bool _announcedSelected(WidgetTester tester, String id) => tester
    .widgetList<Semantics>(find.descendant(of: find.byKey(Key('localShopCard-$id')), matching: find.byType(Semantics)))
    .any((semantics) => semantics.properties.selected == true);

Future<void> _each(WidgetTester tester, Future<void> Function(HostLook look, ({Size frame, double scale}) f) body) =>
    forEachLook(tester, (look) async {
      for (final f in _frames) {
        await body(look, f);
      }
    });

void main() {
  testWidgets('each card shows its title, cost and detail under its key', (tester) async {
    await _each(tester, (look, f) async {
      await _pump(tester, look, f);
      final build = find.byKey(const Key('localShopCard-build'));
      expect(
        find.descendant(of: build, matching: find.text('Build')),
        findsOneWidget,
        reason: '$look $f',
      );
      expect(find.descendant(of: build, matching: find.text('3 ${ShopText.currency}')), findsOneWidget);
      expect(find.descendant(of: build, matching: find.text('One tile')), findsOneWidget);
      expect(find.byKey(const Key('localShopCard-save')), findsOneWidget);
      expect(find.byKey(const Key('localShopCard-road')), findsOneWidget);
      expect(find.text(ShopText.yourShop), findsOneWidget);
    });
  });

  testWidgets('tapping a card picks it with count 1; a disabled card ignores taps', (tester) async {
    await _each(tester, (look, f) async {
      final calls = await _pump(tester, look, f);
      await tester.tap(find.byKey(const Key('localShopCard-save')));
      await tester.tap(find.byKey(const Key('localShopCard-road')), warnIfMissed: false);
      expect(calls.picks, [('save', 1)], reason: '$look $f');
    });
  });

  testWidgets('tapping the picked card raises its count and wraps to 1 after maxCount', (tester) async {
    await _each(tester, (look, f) async {
      final calls = await _pump(tester, look, f, pickedId: 'build');
      await tester.tap(find.byKey(const Key('localShopCard-build')));
      expect(calls.picks.last, ('build', 2), reason: '$look $f');
      final again = await _pump(tester, look, f, pickedId: 'build', pickedCount: 3);
      await tester.tap(find.byKey(const Key('localShopCard-build')));
      expect(again.picks.last, ('build', 1), reason: '$look $f wraps after maxCount');
      final single = await _pump(tester, look, f, pickedId: 'save');
      await tester.tap(find.byKey(const Key('localShopCard-save')));
      expect(single.picks.last, ('save', 1), reason: '$look $f a card with maxCount 1 stays at 1');
    });
  });

  testWidgets('the picked card is marked and shows its count and total', (tester) async {
    await _each(tester, (look, f) async {
      await _pump(tester, look, f, pickedId: 'build', pickedCount: 2);
      bool picked(String id) => tester.widget<LocalShopCard>(find.byKey(Key('localShopCard-$id'))).picked;
      expect(picked('build'), isTrue, reason: '$look $f');
      expect(picked('save'), isFalse);
      expect(_announcedSelected(tester, 'build'), isTrue, reason: '$look $f announces the pick');
      expect(_announcedSelected(tester, 'save'), isFalse, reason: '$look $f');
      expect(_announcedSelected(tester, 'road'), isFalse, reason: '$look $f');
      expect(find.text(ShopText.counted('Build', 2, 6, ShopText.currency)), findsOneWidget);
    });
  });

  testWidgets('a disabled card is greyed to 0.45 opacity in every look and frame; an enabled card is not', (
    tester,
  ) async {
    await _each(tester, (look, f) async {
      await _pump(tester, look, f);
      final road = find.descendant(of: find.byKey(const Key('localShopCard-road')), matching: find.byType(Opacity));
      expect(road, findsOneWidget, reason: '$look $f');
      expect(tester.widget<Opacity>(road).opacity, 0.45, reason: '$look $f');
      final save = find.descendant(of: find.byKey(const Key('localShopCard-save')), matching: find.byType(Opacity));
      expect(save, findsNothing, reason: '$look $f');
    });
  });

  testWidgets('the lock button calls onLock; once locked the cards ignore taps and change calls onChange', (
    tester,
  ) async {
    await _each(tester, (look, f) async {
      final open = await _pump(tester, look, f, pickedId: 'save');
      expect(find.byKey(const Key('localShopChange')), findsNothing, reason: '$look $f');
      await tester.tap(find.byKey(const Key('localShopLock')));
      expect(open.locks, 1);
      final locked = await _pump(tester, look, f, pickedId: 'save', locked: true);
      expect(find.byKey(const Key('localShopLock')), findsNothing);
      await tester.tap(find.byKey(const Key('localShopCard-build')), warnIfMissed: false);
      expect(locked.picks, isEmpty, reason: '$look $f locked cards ignore taps');
      await tester.tap(find.byKey(const Key('localShopChange')));
      expect(locked.changes, 1);
    });
  });

  testWidgets('six cards fit by scrolling with no overflow, and the last one can be picked', (tester) async {
    await _each(tester, (look, f) async {
      final calls = await _pump(tester, look, f, cards: _cards(_maxCards));
      final last = find.byKey(const Key('localShopCard-extra5'));
      await tester.ensureVisible(last);
      await tester.pump();
      await tester.tap(last);
      expect(calls.picks, [('extra5', 1)], reason: '$look $f');
      expect(tester.takeException(), isNull, reason: '$look $f: no overflow');
    });
  });

  testWidgets('the balance line reads "You have N Bolts", singular at 1, and is absent without bolts', (tester) async {
    await _each(tester, (look, f) async {
      await _pump(tester, look, f, bolts: 1);
      expect(find.byKey(const Key('localShopBalance')), findsOneWidget, reason: '$look $f');
      expect(find.text('You have 1 Bolt'), findsOneWidget, reason: '$look $f');
      await _pump(tester, look, f, bolts: 3);
      expect(find.text('You have 3 Bolts'), findsOneWidget, reason: '$look $f');
      await _pump(tester, look, f);
      expect(find.byKey(const Key('localShopBalance')), findsNothing, reason: '$look $f');
    });
  });

  testWidgets('a greyed Build with no tile left reads Road is finished, even with Bolts short', (tester) async {
    const build = ChoiceCard(id: 'build', title: 'Build', cost: 3, enabled: false);
    const save = ChoiceCard(id: 'save', title: 'Save +2');
    await _each(tester, (look, f) async {
      await _pump(tester, look, f, cards: [build, save], bolts: 1, tilesLeft: 0);
      expect(find.text(ShopText.roadFinished), findsOneWidget, reason: '$look $f');
      expect(find.text('Need 3 Bolts, you have 1'), findsNothing, reason: '$look $f');
    });
  });

  testWidgets('a greyed Build with tiles left and Bolts short reads Need 3 Bolts, you have 1', (tester) async {
    const build = ChoiceCard(id: 'build', title: 'Build', cost: 3, enabled: false);
    const save = ChoiceCard(id: 'save', title: 'Save +2');
    await _each(tester, (look, f) async {
      await _pump(tester, look, f, cards: [build, save], bolts: 1, tilesLeft: 3);
      expect(find.text('Need 3 Bolts, you have 1'), findsOneWidget, reason: '$look $f');
      expect(find.text(ShopText.roadFinished), findsNothing, reason: '$look $f');
    });
  });

  testWidgets('the road widget shows above the cards under its own key', (tester) async {
    await _each(tester, (look, f) async {
      await _pump(tester, look, f, road: const SizedBox(key: Key('localRoadStrip'), height: 20));
      final road = tester.getTopLeft(find.byKey(const Key('localRoadStrip'))).dy;
      expect(road, lessThan(tester.getTopLeft(find.byKey(const Key('localShopCard-build'))).dy), reason: '$look $f');
    });
  });

  testWidgets('a greyed Build says why: Need 3 Bolts at 1 Bolt held, Road is finished at 3', (tester) async {
    const build = ChoiceCard(id: 'build', title: 'Build', cost: 3, enabled: false);
    const save = ChoiceCard(id: 'save', title: 'Save +2');
    await _each(tester, (look, f) async {
      await _pump(tester, look, f, cards: [build, save], bolts: 1);
      expect(find.text('Need 3 Bolts, you have 1'), findsOneWidget, reason: '$look $f');
      expect(find.text(ShopText.roadFinished), findsNothing, reason: '$look $f');
      await _pump(tester, look, f, cards: [build, save], bolts: 3);
      expect(find.text(ShopText.roadFinished), findsOneWidget, reason: '$look $f');
      expect(find.text('Need 3 Bolts, you have 3'), findsNothing, reason: '$look $f');
      final saveTexts = find.descendant(of: find.byKey(const Key('localShopCard-save')), matching: find.byType(Text));
      expect(saveTexts, findsOneWidget, reason: '$look $f an enabled card shows no reason');
      final fontDp = (tester.widget<Text>(find.byKey(const Key('localShopReason'))).style?.fontSize ?? 0) * f.scale;
      expect(fontDp, greaterThanOrEqualTo(_minTextDp - _toleranceDp), reason: '$look $f reason text size');
    });
  });

  testWidgets('a short panel lays four cards out in two columns, all inside the viewport and 48 dp tall', (
    tester,
  ) async {
    await _each(tester, (look, shortFrame) async {
      final cards = [
        // Short words: the test font is as wide as it is tall, so a sentence would wrap to a column of letters.
        const ChoiceCard(id: 'build', title: 'Build'),
        const ChoiceCard(id: 'save', title: 'Save'),
        const ChoiceCard(id: 'road', title: 'Road'),
        const ChoiceCard(id: 'extra', title: 'Gate'),
      ];
      await _pump(
        tester,
        look,
        shortFrame,
        cards: cards,
        bolts: 1,
        road: const LocalRoadStrip(
          builtTiles: 2,
          roadLength: 6,
          tokenIndex: 0,
          plannedTiles: 1,
          ownerColor: Colors.red,
          tokenColor: Colors.red,
        ),
        panelHeightPx: _shortPanelHeightPx,
      );
      final viewport = Offset.zero & const Size(_panelWidthPx, _shortPanelHeightPx);
      for (final card in cards) {
        final rect = tester.getRect(find.byKey(Key('localShopCard-${card.id}')));
        final where = '$look $shortFrame ${card.id} $rect';
        expect(viewport.expandToInclude(rect), viewport, reason: where);
        expect(rect.height * shortFrame.scale, greaterThanOrEqualTo(_minTapDp - _toleranceDp), reason: where);
      }
      final build = tester.getTopLeft(find.byKey(const Key('localShopCard-build')));
      final save = tester.getTopLeft(find.byKey(const Key('localShopCard-save')));
      expect(build.dy, save.dy, reason: '$look $shortFrame two to a row');
      expect(tester.takeException(), isNull, reason: '$look $shortFrame');
    });
  });

  testWidgets('on a landscape phone all three cards end above the lock button with no scrolling, in every look', (
    tester,
  ) async {
    // The real fonts: the test font wraps every letter, which no device does.
    await tester.runAsync(loadLookFonts);
    const cards = [
      ChoiceCard(id: 'build', title: 'Build', detail: 'One tile', cost: 3, maxCount: 3),
      ChoiceCard(id: 'save', title: 'Save', detail: 'Keep Bolts'),
      ChoiceCard(id: 'road', title: 'Roadworks', enabled: false),
    ];
    await forEachLook(tester, (look) async {
      for (var fi = 0; fi < _phoneFrames.length; fi++) {
        final f = _phoneFrames[fi];
        await _pump(
          tester,
          look,
          f,
          cards: cards,
          bolts: 1,
          tilesLeft: 3,
          road: const LocalRoadStrip(
            builtTiles: 2,
            roadLength: 6,
            tokenIndex: 0,
            plannedTiles: 1,
            ownerColor: Colors.red,
            tokenColor: Colors.red,
          ),
          panelHeightPx: _phonePanelSizes[fi].height,
          panelWidthPx: _phonePanelSizes[fi].width,
        );
        final areaBottom = tester.getTopLeft(find.byKey(const Key('localShopLock'))).dy;
        for (final card in cards) {
          final rect = tester.getRect(find.byKey(Key('localShopCard-${card.id}')));
          final where = '$look $f ${card.id} $rect area bottom $areaBottom';
          expect(rect.bottom, lessThanOrEqualTo(areaBottom), reason: where);
          expect(rect.height * f.scale, greaterThanOrEqualTo(_minTapDp - _toleranceDp), reason: where);
        }
        final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
        expect(scroll.position.maxScrollExtent, 0, reason: '$look $f needs no scrolling');
        expect(find.byKey(const Key('localShopReason')), findsOneWidget, reason: '$look $f greyed card says why');
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          final fontSize = text.style?.fontSize ?? 0;
          expect(
            fontSize * f.scale,
            greaterThanOrEqualTo(_minTextDp - _toleranceDp),
            reason: '$look $f "${text.data}"',
          );
        }
        expect(tester.takeException(), isNull, reason: '$look $f');
      }
    });
  });

  testWidgets('every tap target is 48 real dp and every text 12 real dp', (tester) async {
    await _each(tester, (look, f) async {
      await _pump(tester, look, f, cards: _cards(_maxCards));
      final targets = [
        for (final card in _cards(_maxCards)) find.byKey(Key('localShopCard-${card.id}')),
        find.byKey(const Key('localShopLock')),
      ];
      for (final target in targets) {
        final size = tester.getSize(target);
        expect(size.height * f.scale, greaterThanOrEqualTo(_minTapDp - _toleranceDp), reason: '$look $f height');
        expect(size.width * f.scale, greaterThanOrEqualTo(_minTapDp - _toleranceDp), reason: '$look $f width');
      }
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        final fontSize = text.style?.fontSize ?? 0;
        expect(fontSize * f.scale, greaterThanOrEqualTo(_minTextDp - _toleranceDp), reason: '$look $f "${text.data}"');
      }
      await _pump(tester, look, f, pickedId: 'save', locked: true);
      final change = tester.getSize(find.byKey(const Key('localShopChange')));
      expect(change.height * f.scale, greaterThanOrEqualTo(_minTapDp - _toleranceDp), reason: '$look $f change');
    });
  });
}
