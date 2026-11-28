import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/host_frame_screen.dart';

import '../support/all_looks.dart';
import 'art/city_art_support.dart';

/// The frames the view is drawn in, with the scale their HostFrame gives (owner, Nov 28): the landscape phone,
/// the tablet and the TV.
const _frames = <({Size frame, double scale})>[
  (frame: Size(1200, 540), scale: 0.667),
  (frame: Size(960, 600), scale: 1.333),
  (frame: Size(960, 540), scale: 2.0),
];

/// A frame drawn small enough that the 22 dp body text would be under the floor without the view's 12 dp minimum.
const _tinyFrame = (frame: Size(1200, 540), scale: 0.4);

/// The smallest text, in real dp, the view may show.
const _minTextDp = 12.0;

const _eightSeats = 8;

/// A seat list long enough to scroll in the narrow frame, where its last row is below the fold.
const _longSeats = 12;

/// How far one drag moves the seat list, in logical px, while the test looks for its last row.
const _scrollStepPx = 40.0;

/// The number of Builds each build-seat makes in the reveal (seats 0, 3, 6 ...); with the standard rules
/// each Build costs 3 Bolts, so it reads "Build 2 = 6 Bolts".
const _buildCount = 2;

CitySnapshot _snapshot() {
  final board = boardFor(_eightSeats);
  return CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: const {},
    tokens: [
      for (var i = 0; i < _eightSeats; i++) Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 1),
    ],
    bolts: null,
    hasRoadworks: false,
  );
}

List<StopSeat> _seats(int count) => [
  for (var i = 0; i < count; i++) StopSeat(id: 'p$i', name: 'Name$i', locked: i.isEven),
];

/// One reveal per seat, cycling through a build, a save and an opened gate; every third is by default.
List<StopReveal> _reveals(int count) => [
  for (var i = 0; i < count; i++)
    StopReveal(
      playerId: 'p$i',
      builds: i % 3 == 0 ? _buildCount : 0,
      saved: i % 3 == 1,
      openedGate: i % 3 == 2,
      byDefault: i == 0,
    ),
];

Future<void> _pump(
  WidgetTester tester,
  HostLook look,
  ({Size frame, double scale}) f, {
  int seats = _eightSeats,
  List<StopReveal>? reveal,
}) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  final screen = HostFrameInfo(
    scale: f.scale,
    frame: f.frame,
    child: SizedBox.fromSize(
      size: f.frame,
      child: HostFrameScreen(
        title: 'Stop',
        body: CityStopView(snapshot: _snapshot(), secondsLeft: 12, seats: _seats(seats), reveal: reveal),
      ),
    ),
  );
  await pumpHostLook(tester, look, screen: screen, size: f.frame);
  await tester.pump();
}

void main() {
  testWidgets('choosing phase shows the map, the timer and a locked in or choosing row per seat', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f);
        expect(find.byType(CityMapView), findsOneWidget, reason: '$look $f');
        expect(find.byKey(const Key('stopMap')), findsOneWidget);
        expect(tester.widget<Text>(find.byKey(const Key('stopTimer'))).data, ShopText.secondsLeft(12));
        for (var i = 0; i < _eightSeats; i++) {
          final text = tester.widget<Text>(find.byKey(Key('stopSeat-p$i'))).data;
          final state = i.isEven ? ShopText.lockedIn : ShopText.choosing;
          expect(text, ShopText.row('Name$i', state), reason: '$look $f seat $i');
        }
        expect(tester.takeException(), isNull, reason: '$look $f: no overflow');
      }
    });
  });

  testWidgets('reveal phase shows every choice, the by-default suffix and Time is up', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f, reveal: _reveals(_eightSeats));
        expect(tester.widget<Text>(find.byKey(const Key('stopTimer'))).data, ShopText.timeUp);
        String row(int i) => tester.widget<Text>(find.byKey(Key('stopSeat-p$i'))).data!;
        // 2 Builds at 3 Bolts each: "Build 2 = 6 Bolts", seat 0 chosen by default.
        expect(row(0), 'Name0: Build 2 = 6 Bolts (by default)', reason: '$look $f');
        expect(row(1), 'Name1: Save +2', reason: '$look $f');
        expect(row(2), 'Name2: Open gate', reason: '$look $f');
        expect(row(3), 'Name3: Build 2 = 6 Bolts', reason: '$look $f');
        expect(tester.takeException(), isNull, reason: '$look $f: no overflow');
      }
    });
  });

  testWidgets('every text is at least 12 real dp tall, even in a frame scaled down to 0.4', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in [..._frames, _tinyFrame]) {
        await _pump(tester, look, f, reveal: _reveals(_eightSeats));
        final texts = find.descendant(of: find.byType(CityStopView), matching: find.byType(Text));
        expect(texts, findsWidgets);
        for (final text in tester.widgetList<Text>(texts)) {
          final size = DefaultTextStyle.of(tester.element(find.byWidget(text))).style.fontSize;
          final fontSize = text.style?.fontSize ?? size ?? 0;
          expect(fontSize * f.scale, greaterThanOrEqualTo(_minTextDp), reason: '$look $f "${text.data}"');
        }
      }
    });
  });

  testWidgets('the view stays inside the width the body gets when the frame is wider', (tester) async {
    await forEachLook(tester, (look) async {
      const wide = (frame: Size(1200, 540), scale: 0.667);
      await _pump(tester, look, wide);
      expect(HostFrameInfo.maybeOf(tester.element(find.byType(CityStopView)))!.extraW, greaterThan(0));
      final body = tester.getRect(find.byKey(const Key('hostFrameBody')));
      final view = tester.getRect(find.byType(CityStopView));
      expect(view.left, greaterThanOrEqualTo(body.left), reason: '$look');
      expect(view.right, lessThanOrEqualTo(body.right), reason: '$look');
      expect(tester.getRect(find.byKey(const Key('stopMap'))).right, lessThanOrEqualTo(body.right));
    });
  });

  testWidgets('a narrow body puts the timer and seats under the map', (tester) async {
    await forEachLook(tester, (look) async {
      const narrow = (frame: Size(480, 540), scale: 1.0);
      await _pump(tester, look, narrow);
      final map = tester.getRect(find.byKey(const Key('stopMap')));
      final timer = tester.getRect(find.byKey(const Key('stopTimer')));
      expect(timer.top, greaterThanOrEqualTo(map.bottom), reason: '$look');
      expect(tester.takeException(), isNull, reason: '$look');
    });
  });

  testWidgets('a seat list longer than the view scrolls until its last row is reachable', (tester) async {
    await forEachLook(tester, (look) async {
      const narrow = (frame: Size(480, 540), scale: 1.0);
      await _pump(tester, look, narrow, seats: _longSeats);
      final list = find.descendant(of: find.byType(CityStopView), matching: find.byType(SingleChildScrollView));
      final last = find.byKey(const Key('stopSeat-p${_longSeats - 1}'));
      final viewport = tester.getRect(list);
      expect(tester.getRect(last).bottom, greaterThan(viewport.bottom), reason: '$look: last row starts hidden');
      await tester.scrollUntilVisible(
        last,
        _scrollStepPx,
        scrollable: find.descendant(of: list, matching: find.byType(Scrollable)),
      );
      await tester.pump();
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(viewport.bottom), reason: '$look: last row reachable');
      expect(tester.takeException(), isNull, reason: '$look: no overflow');
    });
  });
}
