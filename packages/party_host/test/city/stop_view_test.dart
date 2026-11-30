import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/gate_banner.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/host_frame_screen.dart';
import 'package:party_host/src/ui/local_shop_panel.dart';
import 'package:protocol/protocol.dart';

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

/// The most cards a stop offers (maxCards).
const _maxCards = 6;

/// The least width the map gets beside the panel at the 960 px frames, in frame px.
const _minMapWidthPx = 400.0;

/// The smallest tap target, in real dp, and how far a measure may fall under it for the rounding of the scale.
const _minTapDp = 48.0;
const _toleranceDp = 0.05;

/// A seat list long enough to scroll in the narrow frame, where its last row is below the fold.
const _longSeats = 30;

/// How far one drag moves the seat list, in logical px, while the test looks for its last row.
const _scrollStepPx = 40.0;

/// The number of Builds each build-seat makes in the reveal (seats 0, 3, 6 ...); with the standard rules
/// each Build costs 3 Bolts, so it reads "Build 2 = 6 Bolts".
const _buildCount = 2;

/// The fewest seats the fit test tries (a party of 4 to 8), and the least share of the body the map keeps.
const _fewestSeats = 4;
const _minMapShare = 0.35;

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

/// A banner as tall as the gate banner is with a long why line, to stand in the left column.
Widget _banner() => const GateBanner(
  key: Key('gateBanner'),
  headline: 'Mia picks a rival to gate',
  why: 'Every gate round, the winner of the last round picks one rival to hold up on the road.',
  dotColor: Color(0xFF2FCB74),
  maxWhyLines: 1,
);

/// The host phone's shop with the stop's full set of cards (maxCards), nothing picked.
Widget _shop() => LocalShopPanel(
  cards: [
    const ChoiceCard(id: 'build', title: 'Build', detail: 'One tile', cost: 3, maxCount: 3),
    const ChoiceCard(id: 'save', title: 'Save +2', detail: 'Keep Bolts'),
    for (var i = 2; i < _maxCards; i++) ChoiceCard(id: 'extra$i', title: 'Extra $i', cost: 1),
  ],
  pickedId: null,
  pickedCount: 1,
  locked: false,
  onPick: (_, _) {},
  onLock: () {},
  onChange: () {},
);

Future<void> _pump(
  WidgetTester tester,
  HostLook look,
  ({Size frame, double scale}) f, {
  int seats = _eightSeats,
  List<StopReveal>? reveal,
  bool withPanel = false,
  bool withBanner = false,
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
        body: CityStopView(
          snapshot: _snapshot(),
          secondsLeft: 12,
          seats: _seats(seats),
          reveal: reveal,
          localPanel: withPanel ? _shop() : null,
          banner: withBanner ? _banner() : null,
        ),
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
        await _pump(tester, look, f, seats: _fewestSeats);
        expect(find.byType(CityMapView), findsOneWidget, reason: '$look $f');
        expect(find.byKey(const Key('stopMap')), findsOneWidget);
        expect(tester.widget<Text>(find.byKey(const Key('stopTimer'))).data, '12');
        for (var i = 0; i < _fewestSeats; i++) {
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
        await _pump(tester, look, f, seats: _fewestSeats, reveal: _reveals(_fewestSeats));
        expect(tester.widget<Text>(find.byKey(const Key('stopTimeUp'))).data, ShopText.timeUp);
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

  testWidgets('rows that do not fit read compact: name, a short status, no cost, a star for a default', (tester) async {
    await forEachLook(tester, (look) async {
      const phone = (frame: Size(1200, 540), scale: 0.667);
      await _pump(tester, look, phone, reveal: _reveals(_eightSeats), withPanel: true, withBanner: true);
      String row(int i) => tester.widget<Text>(find.byKey(Key('stopSeat-p$i'))).data!;
      expect(row(0), 'Name0: Build 2*', reason: '$look');
      expect(row(1), 'Name1: Save', reason: '$look');
      expect(row(2), 'Name2: Gate', reason: '$look');
      await _pump(tester, look, phone, withPanel: true, withBanner: true);
      expect(row(0), 'Name0: ready', reason: '$look');
      expect(row(1), 'Name1: choosing', reason: '$look');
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

  testWidgets('a narrow body puts the seats under the map and the dial in it', (tester) async {
    await forEachLook(tester, (look) async {
      const narrow = (frame: Size(480, 540), scale: 1.0);
      await _pump(tester, look, narrow);
      final map = tester.getRect(find.byKey(const Key('stopMap')));
      final timer = tester.getRect(find.byKey(const Key('stopTimer')));
      expect(map.contains(timer.center), isTrue, reason: '$look');
      expect(
        tester.getRect(find.byKey(const Key('stopSeat-p0'))).top,
        greaterThanOrEqualTo(map.bottom),
        reason: '$look',
      );
      expect(tester.takeException(), isNull, reason: '$look');
    });
  });

  testWidgets('with a local panel the map, panel and seats do not overlap and stay inside the body', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f, withPanel: true);
        final body = tester.getRect(find.byKey(const Key('hostFrameBody')));
        final map = tester.getRect(find.byKey(const Key('stopMap')));
        final panel = tester.getRect(find.byKey(const Key('stopLocalPanel')));
        final timer = tester.getRect(find.byKey(const Key('stopTimer')));
        final seat = tester.getRect(find.byKey(const Key('stopSeat-p0')));
        final why = '$look $f';
        expect(map.overlaps(panel), isFalse, reason: '$why: map vs panel');
        expect(map.contains(timer.center), isTrue, reason: '$why: the dial stands in the map');
        expect(map.overlaps(seat), isFalse, reason: '$why: map vs seats');
        expect(panel.overlaps(timer), isFalse, reason: '$why: panel vs timer');
        expect(panel.overlaps(seat), isFalse, reason: '$why: panel vs seats');
        for (final r in [map, panel, timer, seat]) {
          expect(r.left, greaterThanOrEqualTo(body.left), reason: why);
          expect(r.right, lessThanOrEqualTo(body.right), reason: why);
        }
        if (f.frame.width == 960) {
          expect(map.width, greaterThanOrEqualTo(_minMapWidthPx), reason: '$why: map width $map');
        }
        expect(tester.takeException(), isNull, reason: '$why: no overflow');
      }
    });
  });

  testWidgets('with a local panel the lock in button is at least 48 real dp tall', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f, withPanel: true);
        final lock = tester.getRect(find.byKey(const Key('localShopLock')));
        expect(lock.height * f.scale, greaterThanOrEqualTo(_minTapDp - _toleranceDp), reason: '$look $f $lock');
      }
    });
  });

  testWidgets('with a local panel a narrow body puts the panel under the map beside the seats', (tester) async {
    await forEachLook(tester, (look) async {
      const narrow = (frame: Size(480, 540), scale: 1.0);
      await _pump(tester, look, narrow, withPanel: true);
      final map = tester.getRect(find.byKey(const Key('stopMap')));
      final panel = tester.getRect(find.byKey(const Key('stopLocalPanel')));
      final timer = tester.getRect(find.byKey(const Key('stopTimer')));
      expect(panel.top, greaterThanOrEqualTo(map.bottom), reason: '$look');
      expect(panel.overlaps(timer), isFalse, reason: '$look');
      expect(tester.takeException(), isNull, reason: '$look');
    });
  });

  testWidgets('without a local panel there is no stopLocalPanel', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, _frames.first);
      expect(find.byKey(const Key('stopLocalPanel')), findsNothing, reason: '$look');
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

  testWidgets('one road crew reveal shows one banner line and a Roadworks row, other rows unchanged', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f, seats: _fewestSeats, reveal: _crewReveals(['p1']));
        final why = '$look $f';
        expect(find.byKey(const Key('stopRoadCrewBanner')), findsOneWidget, reason: why);
        expect(_bannerLines(tester), [ShopText.roadCrewBanner('Name1')], reason: why);
        expect(
          tester.widget<Text>(find.byKey(const Key('stopSeat-p1'))).data,
          ShopText.row('Name1', ShopText.roadworks),
          reason: why,
        );
        expect(tester.widget<Text>(find.byKey(const Key('stopSeat-p2'))).data, 'Name2: Save +2', reason: why);
        expect(tester.takeException(), isNull, reason: '$why: no overflow');
      }
    });
  });

  testWidgets('a road crew reveal chosen by default keeps the by-default suffix on the Roadworks row', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(
        tester,
        look,
        _frames.first,
        seats: _fewestSeats,
        reveal: [const StopReveal(playerId: 'p0', builds: 1, saved: false, byDefault: true, roadCrew: true)],
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('stopSeat-p0'))).data,
        ShopText.row('Name0', ShopText.roadworks + ShopText.byDefault),
        reason: '$look',
      );
    });
  });

  testWidgets('two road crew reveals show one banner line per name with no overflow', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f, reveal: _crewReveals(['p1', 'p4']));
        final why = '$look $f';
        expect(_bannerLines(tester), [ShopText.roadCrewBanner('Name1'), ShopText.roadCrewBanner('Name4')], reason: why);
        expect(
          tester.widget<Text>(find.byKey(const Key('stopSeat-p4'))).data,
          ShopText.row('Name4', ShopText.roadworks),
          reason: why,
        );
        expect(tester.takeException(), isNull, reason: '$why: no overflow');
      }
    });
  });

  testWidgets('no road crew reveal and no reveal at all show no banner', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f, reveal: _reveals(_eightSeats));
        expect(find.byKey(const Key('stopRoadCrewBanner')), findsNothing, reason: '$look $f: reveal without crew');
        await _pump(tester, look, f);
        expect(find.byKey(const Key('stopRoadCrewBanner')), findsNothing, reason: '$look $f: no reveal');
      }
    });
  });

  testWidgets('a banner stands in the left column above the map and meets neither the map nor the countdown', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        for (final withPanel in [false, true]) {
          await _pump(tester, look, f, withPanel: withPanel, withBanner: true);
          final banner = tester.getRect(find.byKey(const Key('gateBanner')));
          final map = tester.getRect(find.byKey(const Key('stopMap')));
          final timer = tester.getRect(find.byKey(const Key('stopTimer')));
          final why = '$look $f panel=$withPanel banner=$banner map=$map timer=$timer';
          expect(banner.overlaps(map), isFalse, reason: '$why: banner vs map');
          expect(banner.overlaps(timer), isFalse, reason: '$why: banner vs timer');
          expect(banner.bottom, lessThanOrEqualTo(map.top), reason: '$why: the banner is above the map');
          expect(banner.right, lessThanOrEqualTo(map.right), reason: '$why: right edge stops at the left column');
          if (withPanel) {
            expect(banner.overlaps(tester.getRect(find.byKey(const Key('stopLocalPanel')))), isFalse, reason: why);
          }
          expect(tester.takeException(), isNull, reason: '$why: no overflow');
        }
      }
    });
  });

  testWidgets('4 to 8 seat rows lie fully inside the seat column without scrolling, banner or not', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        for (final withPanel in [false, true]) {
          for (var seats = _fewestSeats; seats <= _eightSeats; seats++) {
            await _pump(tester, look, f, seats: seats, withPanel: withPanel, withBanner: true);
            final scrollView = find.ancestor(
              of: find.byKey(const Key('stopSeat-p0')),
              matching: find.byType(SingleChildScrollView),
            );
            final list = tester.getRect(scrollView);
            final map = tester.getRect(find.byKey(const Key('stopMap')));
            final body = tester.getRect(find.byKey(const Key('hostFrameBody')));
            final at = '$look $f seats=$seats panel=$withPanel list=$list';
            for (var i = 0; i < seats; i++) {
              final row = tester.getRect(find.byKey(Key('stopSeat-p$i')));
              final why = '$at row $i=$row';
              expect(row.top, greaterThanOrEqualTo(list.top), reason: why);
              expect(row.bottom, lessThanOrEqualTo(list.bottom), reason: why);
              expect(row.right, lessThanOrEqualTo(list.right), reason: why);
            }
            final scroll = tester
                .state<ScrollableState>(find.descendant(of: scrollView, matching: find.byType(Scrollable)))
                .position;
            expect(scroll.maxScrollExtent, 0, reason: '$at: no scrolling needed');
            expect(map.height, greaterThanOrEqualTo(_minMapShare * body.height - 1), reason: '$at map=$map');
            expect(tester.takeException(), isNull, reason: '$at: no overflow');
          }
        }
      }
    });
  });

  testWidgets('the banner and seats stay inside the body, texts are at least 12 real dp', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in [..._frames, _tinyFrame]) {
        await _pump(tester, look, f, reveal: _crewReveals(['p1', 'p4']), withPanel: true);
        final body = tester.getRect(find.byKey(const Key('hostFrameBody')));
        final panel = tester.getRect(find.byKey(const Key('stopLocalPanel')));
        final banner = tester.getRect(find.byKey(const Key('stopRoadCrewBanner')));
        final seat = tester.getRect(find.byKey(const Key('stopSeat-p1')));
        final why = '$look $f';
        for (final r in [banner, seat]) {
          expect(r.left, greaterThanOrEqualTo(body.left), reason: why);
          expect(r.right, lessThanOrEqualTo(body.right), reason: why);
          expect(r.overlaps(panel), isFalse, reason: '$why: no paint in the side column');
        }
        final seatTexts = find.byWidgetPredicate(
          (w) =>
              w is Text &&
              switch (w.key) {
                ValueKey<String>(value: final v) => v.startsWith('stopSeat-'),
                _ => false,
              },
        );
        final bannerTexts = find.descendant(
          of: find.byKey(const Key('stopRoadCrewBanner')),
          matching: find.byType(Text),
        );
        for (final text in [...tester.widgetList<Text>(bannerTexts), ...tester.widgetList<Text>(seatTexts)]) {
          expect((text.style?.fontSize ?? 0) * f.scale, greaterThanOrEqualTo(_minTextDp), reason: '$why ${text.data}');
        }
      }
    });
  });
}

/// A reveal where the road crew built the next tile of each player in [ids]; the others save.
List<StopReveal> _crewReveals(List<String> ids) => [
  for (var i = 0; i < _eightSeats; i++)
    StopReveal(
      playerId: 'p$i',
      builds: ids.contains('p$i') ? 1 : 0,
      saved: !ids.contains('p$i'),
      byDefault: false,
      roadCrew: ids.contains('p$i'),
    ),
];

/// The lines the road crew banner shows, top to bottom.
List<String> _bannerLines(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(of: find.byKey(const Key('stopRoadCrewBanner')), matching: find.byType(Text)),
  ))
    t.data!,
];
