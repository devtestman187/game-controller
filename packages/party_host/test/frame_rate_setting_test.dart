import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/frame_rate_setting.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/stop_reveal_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'city/art/city_art_support.dart';
import 'support/all_looks.dart';
import 'support/host_harness.dart';

const _frameRate = Key('frameRate');
const _row = Key('lookFrameRate');

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LookAndSoundScreen)));

final _board = boardFor(3);

CitySnapshot _snapshot(List<int> built) => CitySnapshot(
  board: _board,
  rules: CityRules.standard,
  tilesBuilt: {for (var i = 0; i < built.length; i++) _board.districts[i].id: built[i]},
  tokens: [for (var i = 0; i < 3; i++) Token(playerId: 'p$i', roadId: _board.districts[i].id, tilePosition: 0)],
  bolts: null,
  hasRoadworks: false,
);

const _seats = [
  StopSeat(id: 'p0', name: 'Ann', locked: true),
  StopSeat(id: 'p1', name: 'Bo', locked: true),
  StopSeat(id: 'p2', name: 'Cy', locked: false),
];

/// The stop view, as a reveal (with steps) or the static map, in the TV look.
Future<void> _pumpStop(WidgetTester tester, {required bool reveal}) async {
  final before = _snapshot([2, 2, 0]);
  final after = _snapshot([4, 3, 0]);
  const builds = [
    StopReveal(playerId: 'p0', builds: 2, saved: false, byDefault: false),
    StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false),
    StopReveal(playerId: 'p2', builds: 0, saved: true, byDefault: false),
  ];
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: const Size(1920, 1080),
    screen: CityStopView(
      snapshot: reveal ? after : before,
      secondsLeft: 12,
      seats: _seats,
      reveal: reveal ? builds : null,
      before: reveal ? before : null,
      revealSteps: reveal ? revealSteps(before: before, after: after, reveal: builds) : null,
      nameOf: (id) => id,
      colorOf: (_) => Colors.red,
    ),
  );
  await tester.pump();
}

void main() {
  group('the frame-time setting', () {
    test('is off by default and a saved on survives a new container', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      ProviderContainer open() {
        final container = ProviderContainer(overrides: [lookPrefsProvider.overrideWithValue(prefs)]);
        addTearDown(container.dispose);
        return container;
      }

      expect(open().read(showFrameRateProvider), isFalse);
      open().read(showFrameRateProvider.notifier).set(true);
      expect(prefs.getBool('look.showFrameRate'), isTrue);
      expect(open().read(showFrameRateProvider), isTrue, reason: 'a new container on the same prefs reads true');
    });

    testWidgets('the Look and sound switch flips it with a tap', (tester) async {
      await pumpHost(tester, screen: const LookAndSoundScreen());
      final container = _container(tester);
      expect(find.text('Show frame times'), findsOneWidget);
      expect(container.read(showFrameRateProvider), isFalse);
      await tester.ensureVisible(find.byKey(_row));
      await tester.tap(find.byKey(_row));
      await tester.pumpAndSettle();
      expect(container.read(showFrameRateProvider), isTrue);
      expect(container.read(lookPrefsProvider).getBool('look.showFrameRate'), isTrue);
      await tester.tap(find.byKey(_row));
      await tester.pumpAndSettle();
      expect(container.read(showFrameRateProvider), isFalse);
    });

    testWidgets('in the TV look the pad reaches the switch and the remote Select toggles it', (tester) async {
      final fake = await pumpHostLook(
        tester,
        HostLook.tv,
        size: const Size(1920, 1080),
        screen: const LookAndSoundScreen(),
      );
      await neutral(tester, fake, ['p1']);
      final container = _container(tester);
      bool onSwitch() {
        final context = FocusManager.instance.primaryFocus?.context;
        final target = find.byKey(_row).evaluate().firstOrNull;
        if (context == null || target == null) return false;
        var found = false;
        context.visitAncestorElements((e) => !(found = e == target));
        return found;
      }

      var moves = 0;
      while (!onSwitch() && moves < 12) {
        await press(tester, fake, 'p1', GamepadButton.dpadDown);
        moves++;
      }
      expect(onSwitch(), isTrue, reason: 'the pad reached the row in $moves moves');
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(container.read(showFrameRateProvider), isTrue);
    });
  });

  group('the readout over the City map', () {
    for (final reveal in [false, true]) {
      final which = reveal ? 'reveal map' : 'stop map';
      final map = reveal ? find.byType(StopRevealMap) : find.byType(CityMapView);

      testWidgets('is absent by default and present when on, over the $which, and the map keeps its rect', (
        tester,
      ) async {
        await _pumpStop(tester, reveal: reveal);
        expect(find.byKey(_frameRate), findsNothing);
        final off = tester.getRect(map);
        final container = ProviderScope.containerOf(tester.element(find.byType(CityStopView)));

        container.read(showFrameRateProvider.notifier).set(true);
        await tester.pump();
        expect(find.byKey(_frameRate), findsOneWidget);
        expect(find.descendant(of: find.byKey(_frameRate), matching: map), findsOneWidget);
        expect(tester.getRect(map), off, reason: 'the map fills the same rect with the readout over it');

        container.read(showFrameRateProvider.notifier).set(false);
        await tester.pump();
        expect(find.byKey(_frameRate), findsNothing);
        expect(tester.getRect(map), off);
      });
    }
  });
}
