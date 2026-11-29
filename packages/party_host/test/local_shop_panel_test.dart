import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/local_shop_card.dart';
import 'package:party_host/src/ui/local_shop_panel.dart';
import 'package:protocol/protocol.dart';

import 'support/all_looks.dart';

/// The frames the panel is drawn in, with the scale their HostFrame gives (owner, Nov 28).
const _frames = <({Size frame, double scale})>[
  (frame: Size(1200, 540), scale: 0.667),
  (frame: Size(960, 600), scale: 1.333),
  (frame: Size(960, 540), scale: 2.0),
];

/// The width a panel gets beside the map, in frame px.
const _panelWidthPx = 300.0;

/// The body height the panel gets, in frame px: the 540 px frame less the header and footer.
const _panelHeightPx = 420.0;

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
        width: _panelWidthPx,
        height: _panelHeightPx,
        child: LocalShopPanel(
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
