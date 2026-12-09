import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/all_looks.dart';
import 'support/night_harness.dart';

/// The TV's device size, in logical px.
const _tvSize = Size(1920, 1080);

/// The wipe's stripes, keyed in ToyWipeRoute; they show while the wipe runs.
final _wipeStripes = find.byKey(const Key('toyWipeStripes'));

NightSettings _settings({required NightPicker picker}) => NightSettings(
  picker: picker,
  cityRush: false,
  length: NightLength.three,
  difficultyMax: Level.easy,
);

/// The start card in the TV look with one phone in the roster, so Start is live.
Future<void> _openCardWithPlayer(WidgetTester tester, {required NightPicker picker}) async {
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: _tvSize,
    screen: const NightStartScreen(seed: 7),
    overrides: [gamePlayersProvider.overrideWith(TestRoster.new)],
  );
  final container = appContainer(tester);
  container.read(nightSettingsProvider.notifier).update(_settings(picker: picker));
  final roster = container.read(gamePlayersProvider.notifier) as TestRoster;
  roster.put([nightPlayer('p1', 1, 'Mia')]);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('night card: Shape Race start opens the night through the wipe', (tester) async {
    await _openCardWithPlayer(tester, picker: NightPicker.host);
    expect(_wipeStripes, findsNothing);
    await tester.tap(find.byKey(const Key('nightShapeRace')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_wipeStripes, findsWidgets, reason: 'the night should open with a ToyWipeRoute');
  });

  testWidgets('night card: the picked start opens the night through the wipe', (tester) async {
    await _openCardWithPlayer(tester, picker: NightPicker.shuffle);
    expect(_wipeStripes, findsNothing);
    await tester.tap(find.byKey(const Key('nightStartPick')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_wipeStripes, findsWidgets, reason: 'the picked start should open with a ToyWipeRoute');
  });
}
