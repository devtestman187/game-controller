import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/host_presence.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/providers.dart';
import 'package:party_host/src/ui/opening_screen.dart';

import 'all_looks.dart';

/// The opening's root, its Skip button and the short version's key, as the system cases name them.
const openingRootKey = Key('openingScreen');
const openingSkipButtonKey = Key('openingSkip');
const openingNextButtonKey = Key('openingNext');
const openingShortFrameKey = Key('openingShort');

const _names = ['MW', 'Sam', 'Ava', 'Leo', 'Zoe', 'Max', 'Ivy', 'Ben'];

/// A home route with one button. It pushes a middle route and then the opening over it, and records every result the
/// opening's route completes with, so a second pop shows as the middle route going away.
class _Launcher extends StatelessWidget {
  const _Launcher({required this.screen, required this.results});

  final Widget Function() screen;
  final List<Object?> results;

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const Key('home'),
    body: Center(
      child: TextButton(
        key: const Key('go'),
        onPressed: () async {
          final nav = Navigator.of(context);
          unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(key: Key('mid')))));
          results.add(await nav.push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen())));
        },
        child: const Text('go'),
      ),
    ),
  );
}

/// One test's opening: how many players, which host, which version and game 1, on a fake clock.
class OpeningPump {
  OpeningPump(
    this.players, {
    this.phone = false,
    this.long = true,
    this.game = VariantGame.shapeRace,
    this.kids = false,
    this.spotlight = true,
    this.baseRules,
  });

  /// The night's rules before its own changes: null is the standard night (a save bonus of 2 and so on).
  final CityRules? baseRules;

  /// Whether cards 1 to 3 dim the map but what they describe (the screen's default).
  final bool spotlight;
  final int players;
  final bool phone;
  final bool long;
  final VariantGame? game;
  final bool kids;
  final results = <Object?>[];
  final away = ValueNotifier<bool>(false);
  int _ms = 0;

  late final night = CityNight.start(
    playerIds: [for (var i = 1; i <= players; i++) 'p$i'],
    kids: kids,
    baseRules: baseRules ?? CityRules.standard,
  );

  OpeningPlan get plan => OpeningPlan.from(night: night, kids: kids, long: long, gameOne: game);

  /// Pushes the opening on a device [size] draws at [ratio] device pixels per logical pixel, and lets 300 ms pass.
  Future<void> open(WidgetTester tester, {Size size = const Size(960, 540), double ratio = 1}) async {
    await pumpHostLook(
      tester,
      phone ? HostLook.menu : HostLook.tv,
      size: size * ratio,
      framed: true,
      overrides: [hostAwayProvider.overrideWithValue(away), if (phone) hostTouchFirstProvider.overrideWithValue(true)],
      screen: _Launcher(
        results: results,
        screen: () => OpeningScreen(
          plan: plan,
          spotlight: spotlight,
          snapshot: citySnapshot(night),
          nameOf: (id) => _names[int.parse(id.substring(1)) - 1],
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('go')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    _ms = 300;
  }

  /// Runs the fake clock on to [seconds] after the opening was pushed.
  Future<void> at(WidgetTester tester, double seconds) async {
    final target = (seconds * 1000).round();
    if (target > _ms) await tester.pump(Duration(milliseconds: target - _ms));
    _ms = target;
  }

  /// Presses Next (a tap) and draws one frame. Nothing else moves a card on.
  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(openingNextButtonKey));
    await tester.pump();
  }

  /// Lets the route's pop animation finish.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
}
