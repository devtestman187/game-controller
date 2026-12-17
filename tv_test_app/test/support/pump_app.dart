import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';
import 'package:puzzle_game/puzzle_game.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvtest/main.dart';
import 'package:tvtest/src/tv_host_setup.dart';

/// The fake sound player the last [pumpApp] mounted.
late FakeSoundPlayer sounds;

/// The fake screen-awake adapter the last [pumpApp] mounted.
late FakeScreenAwake awake;

/// Scrolls a button into view first: the pairing panel scrolls at TV size.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

/// Mounts the TV app with every platform input replaced by a fake: the host
/// service, the sounds, the screen-awake adapter, and the shell's own
/// providers (identity, folders, uploader). The screens come from
/// `party_host`; the app is the shell.
///
/// [localPlayer] replaces the local player source, as the Windows build's
/// keyboard player would. [game] is the app's debug start (none by default,
/// as a plain build has) and [state] the host it shows (the sample host by
/// default). [settle] waits until nothing is scheduled before returning; a
/// game screen animates for as long as it runs, so its tests pass false.
/// [clock] is the device's time for Auto's palette: midday unless a test says
/// otherwise, so no test turns Night after 19:00 (Claude's 4a review: five
/// home_look tests failed in the evening).
///
/// [consent] is the stats answer this launch starts with, kept as the app
/// keeps it: true (already answered) unless a test passes null (never asked,
/// so the first launch asks). [keptPrefs] are the answers an earlier launch
/// left behind, which the app reads at startup. [crashAvailable] is whether
/// this build could send crash reports (it has a DSN), so the launch asks the
/// crash question too; false keeps the plain build's single question.
Future<FakeHostService> pumpApp(
  WidgetTester tester, {
  Size size = const Size(960, 540),
  bool? consent = true,
  Map<String, Object> keptPrefs = const {},
  bool crashAvailable = false,
  List<Map<String, Object?>> sessions = const [],
  LocalPlayerSourceFactory? localPlayer,
  String game = '',
  HostViewState? state,
  bool settle = true,
  DateTime Function()? clock,
  List<Override> overrides = const [],
}) async {
  sounds = FakeSoundPlayer();
  awake = FakeScreenAwake();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fake = FakeHostService(state ?? sampleState(), consent: consent);
  fake.stats.summaries.addAll(sessions);
  SharedPreferences.setMockInitialValues({...keptPrefs, statsConsentKey: ?consent});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        crashAvailableProvider.overrideWithValue(crashAvailable),
        puzzleLibraryProvider.overrideWith((ref) => testPuzzles()),
        hostServiceProvider.overrideWithValue(fake),
        soundPlayerProvider.overrideWithValue(sounds),
        screenAwakeProvider.overrideWithValue(awake),
        hostIdentityProvider.overrideWithValue(tvHostIdentity()),
        hostDirectoriesProvider.overrideWithValue(const TvDirectories()),
        sessionUploaderProvider.overrideWith((ref) => tvUploader()),
        // The TV app runs the TV look, as `main.dart` sets it: the TV's type
        // and sizes, measured as the TV draws them (M13 3d, rule 1).
        toyTvProvider.overrideWithValue(true),
        lookClockProvider.overrideWithValue(clock ?? () => DateTime(2026, 11, 8, 12)),
        if (localPlayer != null) localPlayerSourceProvider.overrideWithValue(localPlayer),
        ...overrides,
      ],
      // A still sky above the app, as every widget test that settles needs
      // (the sky drifts for as long as a menu is open).
      child: ToyStillSky(child: TvTestApp(game: game)),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return fake;
}

/// Home → Play → Arena.
Future<void> openArena(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('openPlay')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('pickArena')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// The puzzles, read straight from the package's data files (the asset
/// bundle loads them outside the test's clock).
PuzzleLibrary testPuzzles() {
  const dir = '../packages/puzzle_game/puzzles';
  final index = jsonDecode(File('$dir/index.json').readAsStringSync()) as Map<String, Object?>;
  return PuzzleLibrary([
    for (final id in (index['puzzles'] as List).cast<String>()) Puzzle.parse(File('$dir/$id.json').readAsStringSync()),
  ]);
}
