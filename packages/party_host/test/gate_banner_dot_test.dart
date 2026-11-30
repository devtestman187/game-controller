import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:protocol/protocol.dart';

import 'support/all_looks.dart';
import 'support/night_harness.dart';

const _seats = ['p1', 'p2', 'p3'];
const _nightRounds = 5;
const _pickerNumber = 1;
const _chosenSlot = 4;
const _chosen = PlayerCharacter(colourSlot: _chosenSlot, accessory: PlayerAccessory.crown);
final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

/// A scheduler that never fires, so no timer is left over.
Timer _idle(Duration _, void Function() fire) => Timer(const Duration(days: 1), fire)..cancel();

/// A TV-sized device and a phone-host frame size, the two sizes the dot is measured at (no device scale applied).
const _tvSize = Size(1280, 800);
const _phoneSize = Size(1200, 540);

/// Mounts a gate stop whose picker is p1, with [character] as p1's chosen character; with [isOnRoster] false the
/// roster lacks p1. Returns the function that ends the night and awaits the stop; call it at the end of the body.
Future<Future<void> Function()> _mount(
  WidgetTester tester,
  HostLook look,
  PlayerCharacter? character, {
  Size size = _tvSize,
  bool isOnRoster = true,
}) async {
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  await pumpHostLook(
    tester,
    look,
    size: size,
    screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
    overrides: [
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightScheduleProvider.overrideWithValue(_idle),
      cityStopRoundsProvider.overrideWithValue(
        StopRounds(
          nowMs: () => 0,
          listsChoices: (id) => true,
          roundFor: (present, setup, timing) =>
              ChoiceRound(server: server, players: present, localPlayers: const {'p1'}, setup: setup, timing: timing),
        ),
      ),
    ],
  );
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    if (isOnRoster) GamePlayer(id: 'p1', number: _pickerNumber, nickname: 'Mia', local: true, character: character),
    nightPlayer('p2', 2, 'Sam'),
    nightPlayer('p3', 3, 'Kim'),
  ]);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, _seats);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  final flow = NightFlowController(rounds: _nightRounds);
  addTearDown(flow.dispose);
  final stop = container.read(cityStopProvider.notifier).run(night.rules.gateGame, flow);
  await tester.pump();
  // Ending the night makes the pending stop return, so the test can await it before the tree comes down.
  return () async {
    container.read(partyNightProvider.notifier).end();
    await tester.pump();
    await stop;
  };
}

Color _dotColor(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(find.byKey(const Key('gateBannerDot')));
  return (box.decoration as BoxDecoration).color!;
}

void main() {
  testWidgets('the banner dot is the badge color of the picker\'s chosen character, in every look', (tester) async {
    await forEachLook(tester, (look) async {
      final finish = await _mount(tester, look, _chosen);
      final colors = ToyLookScope.of(tester.element(find.byKey(const Key('gateBannerDot')))).colors;
      expect(_dotColor(tester), ToyCharacter.of(_chosen, _pickerNumber).colourIn(colors), reason: '$look badge color');
      expect(_dotColor(tester), colors.player(_chosenSlot), reason: '$look slot $_chosenSlot color');
      expect(_dotColor(tester), isNot(colors.player(_pickerNumber)), reason: '$look not the number color');
      await finish();
    });
  });

  testWidgets('the banner dot of a picker with no character is the palette color of the number, not 0, in every look', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      final finish = await _mount(tester, look, null);
      final colors = ToyLookScope.of(tester.element(find.byKey(const Key('gateBannerDot')))).colors;
      // A regression pin: the old expression painted the same palette color for this picker.
      expect(_dotColor(tester), colors.player(_pickerNumber), reason: '$look no character');
      expect(_dotColor(tester), isNot(const Color(0x00000000)), reason: '$look not Color(0)');
      await finish();
    });
  });

  testWidgets('the banner dot of a picker missing from the roster is the palette color of number 0, not Color(0)', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      final finish = await _mount(tester, look, null, isOnRoster: false);
      final colors = ToyLookScope.of(tester.element(find.byKey(const Key('gateBannerDot')))).colors;
      expect(_dotColor(tester), colors.player(0), reason: '$look missing picker');
      expect(_dotColor(tester), isNot(const Color(0x00000000)), reason: '$look not Color(0)');
      await finish();
    });
  });

  testWidgets('the banner dot is as wide as the headline text is high, at a TV and a phone host size', (tester) async {
    await forEachLook(tester, (look) async {
      for (final size in [_tvSize, _phoneSize]) {
        await tester.pumpWidget(const SizedBox.shrink());
        final finish = await _mount(tester, look, _chosen, size: size);
        final headline = tester.widget<Text>(
          find.descendant(of: find.byKey(const Key('gateBanner')), matching: find.byType(Text)).first,
        );
        final fontSize = headline.style!.fontSize!;
        expect(tester.getSize(find.byKey(const Key('gateBannerDot'))).width, fontSize, reason: '$look $size');
        await finish();
      }
    });
  });

  testWidgets('the banner border is as wide as the look\'s outline, in every look', (tester) async {
    await forEachLook(tester, (look) async {
      final finish = await _mount(tester, look, null);
      final banner = tester.widget<DecoratedBox>(
        find.descendant(of: find.byKey(const Key('gateBanner')), matching: find.byType(DecoratedBox)).first,
      );
      final border = (banner.decoration as BoxDecoration).border! as Border;
      final sizes = ToyLookScope.of(tester.element(find.byKey(const Key('gateBannerDot')))).sizes;
      expect(border.top.width, sizes.outlineWidth, reason: '$look outline');
      await finish();
    });
  });
}
