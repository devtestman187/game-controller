import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/all_looks.dart';
import 'support/host_harness.dart';
import 'support/night_harness.dart';

/// The TV's device size, in logical px.
const _tvSize = Size(1920, 1080);

NightSettings _settings({required NightPicker picker, required bool cityRush}) => NightSettings(
  picker: picker,
  cityRush: cityRush,
  length: cityRush ? NightLength.five : NightLength.three,
  difficultyMax: Level.easy,
);

/// The start card in the TV look on a roster the test sets by hand, [players] to begin with.
Future<({ProviderContainer container, TestRoster roster})> _openCard(
  WidgetTester tester, {
  List<GamePlayer> players = const [],
  NightPicker picker = NightPicker.host,
  bool cityRush = false,
}) async {
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: _tvSize,
    screen: const NightStartScreen(seed: 7),
    overrides: [gamePlayersProvider.overrideWith(TestRoster.new)],
  );
  final container = appContainer(tester);
  container.read(nightSettingsProvider.notifier).update(_settings(picker: picker, cityRush: cityRush));
  final roster = container.read(gamePlayersProvider.notifier) as TestRoster;
  if (players.isNotEmpty) roster.put(players);
  await tester.pumpAndSettle();
  return (container: container, roster: roster);
}

/// Whether the primary focus sits on the widget keyed [key], or under it.
bool _focusUnder(WidgetTester tester, String key) {
  final node = FocusManager.instance.primaryFocus;
  final target = find.byKey(Key(key));
  if (node == null || target.evaluate().isEmpty) return false;
  final context = node.context;
  if (context == null) return false;
  var found = false;
  context.visitAncestorElements((element) {
    if (element == target.evaluate().first) found = true;
    return !found;
  });
  return found || context == target.evaluate().first;
}

String _heldBy(WidgetTester tester) {
  final node = FocusManager.instance.primaryFocus;
  return 'primaryFocus=${node?.debugLabel} context=${node?.context?.widget.runtimeType}';
}

final _one = [nightPlayer('p1', 1, 'Mia')];

void main() {
  const startCases = [
    (name: 'Shape Race', key: 'nightShapeRace', picker: NightPicker.host, cityRush: false),
    (name: 'the picked start', key: 'nightStartPick', picker: NightPicker.director, cityRush: false),
    (name: 'Shape Race with City Rush on', key: 'nightShapeRace', picker: NightPicker.host, cityRush: true),
    (name: 'the picked start with City Rush on', key: 'nightStartPick', picker: NightPicker.director, cityRush: true),
  ];
  const selectKeys = [(name: 'Select', key: LogicalKeyboardKey.select), (name: 'Enter', key: LogicalKeyboardKey.enter)];

  group('F1: a phone joins an open card, and Start takes the remote', () {
    for (final c in startCases) {
      for (final k in selectKeys) {
        testWidgets('${c.name}: ${k.name} starts the night with no D-pad move', (tester) async {
          final (:container, :roster) = await _openCard(tester, picker: c.picker, cityRush: c.cityRush);
          roster.put(_one);
          await tester.pumpAndSettle();
          expect(
            _focusUnder(tester, c.key),
            isTrue,
            reason: 'Start holds the focus once it is live: ${_heldBy(tester)}',
          );
          await tester.sendKeyEvent(k.key);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(
            container.read(partyNightProvider),
            isNotNull,
            reason: '${k.name} started the night: ${_heldBy(tester)}',
          );
          await tester.pump(const Duration(seconds: 90));
        });
      }
    }
  });

  testWidgets('F2: a D-pad move to Set up while waiting is kept when a phone joins', (tester) async {
    final (container: _, :roster) = await _openCard(tester);
    var moves = 0;
    while (!_focusUnder(tester, 'nightSetup') && moves < 12) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      moves++;
    }
    expect(_focusUnder(tester, 'nightSetup'), isTrue, reason: 'the D-pad reached Set up: ${_heldBy(tester)}');
    roster.put(_one);
    await tester.pumpAndSettle();
    expect(_focusUnder(tester, 'nightSetup'), isTrue, reason: 'the join keeps the focus: ${_heldBy(tester)}');
  });

  testWidgets('F2b: the default focus at mount, with no D-pad move, ends on Start at the join', (tester) async {
    await _openCard(tester);
    final atMount = _heldBy(tester);
    final startedOnStart = _focusUnder(tester, 'nightShapeRace');
    final roster = appContainer(tester).read(gamePlayersProvider.notifier) as TestRoster;
    roster.put(_one);
    await tester.pumpAndSettle();
    expect(
      _focusUnder(tester, 'nightShapeRace'),
      isTrue,
      reason: 'at mount: $atMount (on Start: $startedOnStart); after the join: ${_heldBy(tester)}',
    );
  });

  testWidgets('F3: a double Select starts one night and one route', (tester) async {
    final (:container, :roster) = await _openCard(tester);
    roster.put(_one);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(container.read(partyNightProvider), isNotNull, reason: _heldBy(tester));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(NightStartScreen), findsOneWidget, reason: 'one Back leaves the one route');
    expect(container.read(partyNightProvider), isNull, reason: 'the unplayed night is dropped');
  });

  testWidgets('F4 (control): a roster at mount gives Start the focus at once, and Select starts', (tester) async {
    final (:container, roster: _) = await _openCard(tester, players: _one);
    expect(_focusUnder(tester, 'nightShapeRace'), isTrue, reason: _heldBy(tester));
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(container.read(partyNightProvider), isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
  });
}
