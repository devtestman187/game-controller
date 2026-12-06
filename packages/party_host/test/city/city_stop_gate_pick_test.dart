import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/gate_banner.dart';
import 'package:party_host/src/ui/local_shop_card.dart';
import 'package:party_host/src/ui/map_shop/map_shop_cards.dart' show CardTile;

import '../support/all_looks.dart';
import '../support/night_harness.dart';

/// The fake clock's start, in ms.
const _startMs = 1000;
const _seats = ['p1', 'p2', 'p3'];
const _nightRounds = 5;
final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

/// A device the stop is drawn on and the frame its HostFrame lays out for it (owner, Nov 28): the landscape phone,
/// the tablet and the TV. The device is the frame times the scale, so the real HostFrame gives the frame and the
/// scale back.
typedef _Frame = ({Size device, Size frame, double scale});

const _frames = <_Frame>[
  (device: Size(800, 360), frame: Size(1200, 540), scale: 0.667),
  (device: Size(1280, 800), frame: Size(960, 600), scale: 1.333),
  (device: Size(1920, 1080), frame: Size(960, 540), scale: 2.0),
];

/// The left column's width, in frame px, from which the banner's why line stays whole (the panel's switch).
const _wideLeftColumnPx = 900.0;

/// How far the scale the frame reports may differ from the table's, which is rounded to three places.
const _scaleToleranceFactor = 0.001;

/// The smallest tap target, in real dp, and how far a measure may fall under it for the rounding of the scale.
const _minTapDp = 48.0;
const _toleranceDp = 0.05;

/// The side of a card too small to tap, in px, which the tap-target check must refuse.
const _tooSmallCardPx = 24.0;

/// How far past the pick's end the fake time goes, so its end timer has fired.
const _pastEnd = Duration(seconds: 1);

final class _Clock {
  int ms = _startMs;
}

/// A scheduler the test fires by hand, so no test waits in real time.
final class _Scheduler {
  final List<void Function()> fires = [];

  Timer schedule(Duration after, void Function() fire) {
    fires.add(fire);
    return _NoTimer();
  }
}

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// A mounted gate game night: [p1] won the last round outright and is the host phone's local player unless
/// [remoteWinner], when [p2] is the local player and no phone but [p2] lists the choices capability.
final class _Rig {
  _Rig(this.night, this.rounds, this.scheduler, this.clock, this.done);

  final CityNight night;
  final List<ChoiceRound> rounds;
  final _Scheduler scheduler;
  final _Clock clock;
  final Future<void> done;

  /// Closes the build round, fires the reveal's wait and settles, so no timer or future is left over.
  Future<void> finish(WidgetTester tester) async {
    rounds.last.close();
    await tester.pump();
    await tester.pump();
    scheduler.fires.last();
    await done;
    await tester.pumpAndSettle();
  }
}

Future<_Rig> _mount(
  WidgetTester tester,
  HostLook look, {
  required Size device,
  bool remoteWinner = false,
  NightSettings? settings,
}) async {
  final scheduler = _Scheduler();
  final clock = _Clock();
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  final localId = remoteWinner ? 'p2' : 'p1';
  final rounds = <ChoiceRound>[];
  await pumpHostLook(
    tester,
    look,
    size: device,
    screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
    overrides: [
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightScheduleProvider.overrideWithValue(scheduler.schedule),
      cityStopRoundsProvider.overrideWithValue(
        StopRounds(
          nowMs: () => clock.ms,
          listsChoices: (id) => id == localId || (!remoteWinner && id != 'p1'),
          roundFor: (present, setup, timing) {
            final round = ChoiceRound(
              server: server,
              players: present,
              localPlayers: {localId},
              setup: setup,
              timing: timing,
            );
            rounds.add(round);
            return round;
          },
        ),
      ),
    ],
  );
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    GamePlayer(id: 'p1', number: 1, nickname: 'Mia', local: !remoteWinner),
    GamePlayer(id: 'p2', number: 2, nickname: 'Sam', local: remoteWinner),
    nightPlayer('p3', 3, 'Kim'),
  ]);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(settings ?? _cityRush, _seats);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  final flow = NightFlowController(rounds: _nightRounds);
  addTearDown(flow.dispose);
  final done = container.read(cityStopProvider.notifier).run(night.rules.gateGame, flow);
  await tester.pump();
  return _Rig(night, rounds, scheduler, clock, done);
}

/// The ids of the cards the local shop shows, in the order they are drawn: the TV's panel in the TV look, the shared
/// rail on the host phone (map-home A4).
List<String> _cardIds(WidgetTester tester) => [
  for (final card in tester.widgetList<LocalShopCard>(find.byType(LocalShopCard))) card.card.id,
  for (final tile in tester.widgetList<CardTile>(find.byType(CardTile))) tile.card.id,
];

/// The key of the card [id] and of Lock in: the TV's panel in the TV look, the rail on the host phone.
Key _cardKey(HostLook look, String id) => look == HostLook.tv
    ? Key('localShopCard-$id')
    : switch (id) {
        stopBuildId => const Key('railBuild'),
        stopSaveId => const Key('railSave'),
        _ => Key('railCard-$id'),
      };

Key _lockKey(HostLook look) => Key(look == HostLook.tv ? 'localShopLock' : 'railLock');

/// The key of the shop that is up: the TV's panel or the rail.
Key _shopKey(HostLook look) => Key(look == HostLook.tv ? 'stopLocalPanel' : 'mapShopRail');

Future<void> _passPick(WidgetTester tester, _Rig rig) async {
  rig.clock.ms += (gatePickDuration + _pastEnd).inMilliseconds;
  await tester.pump(gatePickDuration + _pastEnd);
  await tester.pump();
}

/// Whether a card drawn as [rect] is a tap target; the device pixel ratio is 1, so the rect is already in real dp.
bool _isTapTarget(Rect rect) => rect.height >= _minTapDp - _toleranceDp && rect.width >= _minTapDp - _toleranceDp;

void main() {
  test('a card of $_tooSmallCardPx px is not a tap target and one of $_minTapDp dp is', () {
    expect(_isTapTarget(const Rect.fromLTWH(0, 0, _tooSmallCardPx, _tooSmallCardPx)), isFalse);
    expect(_isTapTarget(const Rect.fromLTWH(0, 0, _minTapDp, _tooSmallCardPx)), isFalse);
    expect(_isTapTarget(const Rect.fromLTWH(0, 0, _tooSmallCardPx, _minTapDp)), isFalse);
    expect(_isTapTarget(const Rect.fromLTWH(0, 0, _minTapDp, _minTapDp)), isTrue);
  });

  group('the gate pick on the host phone', () {
    for (final f in _frames) {
      testWidgets(
        'the host-phone winner picks a rival on the local panel in the ${f.frame} frame at ${f.scale}, then sees '
        'Build and Save, in every look',
        (tester) async {
          await forEachLook(tester, (look) async {
            final rig = await _mount(tester, look, device: f.device);
            expect(find.byKey(_shopKey(look)), findsOneWidget);
            final info = HostFrameInfo.of(tester.element(find.byType(HostFrameScreen)));
            expect(info.scale, closeTo(f.scale, _scaleToleranceFactor), reason: '$look frame scale');
            expect(info.frame.width, closeTo(f.frame.width, 1), reason: '$look frame width');
            expect(info.frame.height, closeTo(f.frame.height, 1), reason: '$look frame height');
            expect(_cardIds(tester), [
              '${gateCardPrefix}p2',
              '${gateCardPrefix}p3',
            ], reason: 'one card per rival, in order');
            for (final id in _cardIds(tester)) {
              final rect = tester.getRect(find.byKey(_cardKey(look, id)));
              expect(_isTapTarget(rect), isTrue, reason: '$look $id $rect at ${f.scale}');
            }
            expect(tester.takeException(), isNull, reason: '$look no overflow in the pick');

            await tester.tap(find.byKey(_cardKey(look, '${gateCardPrefix}p3')));
            await tester.pump();
            await tester.tap(find.byKey(_lockKey(look)));
            await tester.pump();
            expect(rig.night.board.gate, isNull, reason: 'the gate is placed when the pick ends, not before');
            await _passPick(tester, rig);

            final gate = rig.night.board.gate;
            final expected = gateOn(rig.night, 'p3');
            expect(gate, isNotNull, reason: 'the gate is on the rival picked');
            expect(gate!.roadId, expected.roadId);
            expect(gate.tileIndex, expected.tileIndex);
            expect(gate.kind, expected.kind);
            expect(rig.rounds, hasLength(2), reason: 'the build round follows the pick');
            expect(_cardIds(tester), [stopBuildId, stopSaveId]);
            expect(tester.takeException(), isNull, reason: '$look no overflow in the build panel');
            await rig.finish(tester);
            expect(tester.takeException(), isNull);
          });
        },
      );
    }

    for (final f in _frames) {
      testWidgets('the banner headline and why line are each one row, as the left column is under 900 px, in the '
          '${f.frame} frame at ${f.scale}, in every look', (tester) async {
        await forEachLook(tester, (look) async {
          final rig = await _mount(tester, look, device: f.device);
          final banner = tester.widget<GateBanner>(find.byKey(const Key('gateBanner')));
          // The TV's map is the left column; the host phone's map shop is the whole screen, drawn in device px, and its banner
          // is held to 420 px.
          final leftColumnPx = tester.getRect(find.byKey(const Key('stopMap'))).width / f.scale;
          if (look == HostLook.tv) {
            expect(leftColumnPx, lessThan(_wideLeftColumnPx), reason: '$look the map is the left column wide');
          }
          expect(banner.maxWhyLines, 1, reason: '$look left column ${leftColumnPx.round()} frame px wide');
          final headline = tester
              .widgetList<Text>(find.descendant(of: find.byKey(const Key('gateBanner')), matching: find.byType(Text)))
              .first;
          expect(headline.data, banner.headline, reason: '$look the first text in the banner is the headline');
          expect(headline.maxLines, 1, reason: '$look the headline is one row, as the why line is');
          await _passPick(tester, rig);
          await rig.finish(tester);
        });
      });
    }

    testWidgets('a winner on a phone without the choices capability gets no pick round and nobody is gated', (
      tester,
    ) async {
      final rig = await _mount(tester, HostLook.menu, device: _frames.first.device, remoteWinner: true);

      expect(rig.rounds, hasLength(1), reason: 'no pick round, only the build round');
      expect(rig.rounds.single.setup.title, ShopText.title);
      expect(rig.night.board.gate, isNull);
      expect(find.byKey(_cardKey(HostLook.menu, stopBuildId)), findsOneWidget);
      expect(find.byKey(_cardKey(HostLook.menu, stopSaveId)), findsOneWidget);
      expect(_cardIds(tester).any((id) => id.startsWith(gateCardPrefix)), isFalse);
      await rig.finish(tester);
      expect(rig.night.board.gate, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'the banner names the picker and why during the pick and the rival after, the panel says Gate a rival',
      (tester) async {
        await forEachLook(tester, (look) async {
          final rig = await _mount(tester, look, device: _frames.first.device);
          expect(find.byKey(const Key('gateBanner')), findsOneWidget, reason: '$look banner during the pick');
          expect(find.text(ShopText.gatePickBanner('Mia')), findsOneWidget);
          expect(find.text(ShopText.gateWhy('Mia', rig.night.rules.gateGame)), findsOneWidget);
          expect(find.byKey(const Key('gateBannerDot')), findsOneWidget);
          // The rail has no title: the TV's panel says "Gate a rival", the rail's gate pick is its rival cards alone.
          expect(
            find.text(ShopText.gatePickTitle),
            look == HostLook.tv ? findsOneWidget : findsNothing,
            reason: '$look',
          );
          expect(find.text(ShopText.yourShop), findsNothing, reason: '$look not "Your shop" while picking');

          await tester.tap(find.byKey(_cardKey(look, '${gateCardPrefix}p3')));
          await tester.pump();
          await tester.tap(find.byKey(_lockKey(look)));
          await tester.pump();
          await _passPick(tester, rig);

          expect(find.text(ShopText.gatePlaced('Kim')), findsOneWidget, reason: '$look banner after the pick');
          expect(find.text(ShopText.gatePickBanner('Mia')), findsNothing);
          expect(find.byKey(const Key('gateBannerDot')), findsNothing);
          expect(find.text(ShopText.yourShop), look == HostLook.tv ? findsOneWidget : findsNothing, reason: '$look');
          expect(tester.takeException(), isNull);
          await rig.finish(tester);
        });
      },
    );

    testWidgets('a pick nobody made leaves no banner once the build round starts', (tester) async {
      final rig = await _mount(tester, HostLook.menu, device: _frames.first.device);
      await _passPick(tester, rig);

      expect(find.byKey(const Key('gateBanner')), findsNothing);
      await rig.finish(tester);
    });

    testWidgets('a stop with no gate pick has no banner and the panel says Your shop, in every look', (tester) async {
      await forEachLook(tester, (look) async {
        final rig = await _mount(tester, look, device: _frames.first.device, remoteWinner: true);
        expect(find.byKey(const Key('gateBanner')), findsNothing, reason: '$look build-only stop');
        expect(find.text(ShopText.yourShop), look == HostLook.tv ? findsOneWidget : findsNothing, reason: '$look');
        expect(find.text(ShopText.gatePickTitle), findsNothing);
        await rig.finish(tester);
      });
    });

    testWidgets('a kids night has no gate pick and no banner, in every look', (tester) async {
      await forEachLook(tester, (look) async {
        final rig = await _mount(
          tester,
          look,
          device: _frames.first.device,
          settings: NightSettings.kids.copyWith(cityRush: true),
        );
        expect(rig.rounds, hasLength(1), reason: '$look only the build round');
        expect(find.byKey(const Key('gateBanner')), findsNothing);
        expect(find.text(ShopText.gatePickTitle), findsNothing);
        expect(find.text(ShopText.yourShop), look == HostLook.tv ? findsOneWidget : findsNothing, reason: '$look');
        await rig.finish(tester);
        expect(rig.night.board.gate, isNull);
      });
    });

    testWidgets('with nobody picking, the ten seconds run out and no gate is placed', (tester) async {
      final rig = await _mount(tester, HostLook.menu, device: _frames.first.device);
      expect(find.byKey(_cardKey(HostLook.menu, '${gateCardPrefix}p2')), findsOneWidget);

      await _passPick(tester, rig);

      expect(gatePickDuration, const Duration(seconds: 10));
      expect(rig.night.board.gate, isNull);
      expect(rig.rounds, hasLength(2), reason: 'the build round follows the unanswered pick');
      expect(_cardIds(tester), [stopBuildId, stopSaveId]);
      await rig.finish(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
