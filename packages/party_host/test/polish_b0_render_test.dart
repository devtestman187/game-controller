import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' show Colors;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart' show CityCell, cityRoadIds;
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/structures.dart';
import 'package:party_host/testing.dart';

import 'support/host_harness.dart';
import 'support/lobby_harness.dart';
import 'support/night_harness.dart';
import 'support/opening_pump.dart';
import 'support/toy_fonts.dart';

/// Polish B0: real-font pictures of batch A's screens, written to build/polish-b/ for a person to look at. Each test asserts
/// that its screen drew (the keys it needs are on screen) and that each picture file was written; the pictures are not
/// compared pixel by pixel.
const _folder = 'build/polish-b';

/// Where the lobby shots (life switch on) go.
const _folderC = 'build/polish-c';

/// The whole view as it is drawn, at pixel ratio 1, as PNG bytes; also written to `build/polish-b/<name>.png`. The PNG
/// encode and the file write need the real event loop, so they run inside [WidgetTester.runAsync].
Future<List<int>> _shot(WidgetTester tester, String name, {String folder = _folder}) async {
  await tester.pump();
  final view = tester.view;
  final size = view.physicalSize / view.devicePixelRatio;
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final bytes = await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    final file = File('$folder/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(png);
    return png;
  });
  expect(File('$folder/$name.png').lengthSync(), greaterThan(1000), reason: name);
  return bytes!;
}

/// Checks that the widget under [finder] is drawn wholly inside the view.
void expectInsideView(WidgetTester tester, Finder finder) {
  final rect = tester.getRect(finder);
  final view = tester.view;
  final size = view.physicalSize / view.devicePixelRatio;
  expect(
    rect.left >= 0 && rect.top >= 0 && rect.right <= size.width && rect.bottom <= size.height,
    isTrue,
    reason: '$finder is at $rect, outside $size',
  );
}

/// Home, then Play, then Party night, then its Bumper Round played out to its results card (the same steps as
/// end_night_arena_test's nightRoundResults, copied here). A phone host's party menu ends the night when [phoneHost].
Future<void> _roundResults(WidgetTester tester, {bool phoneHost = false}) async {
  final fake = await pumpHost(
    tester,
    screen: const StubHome(),
    overrides: [if (phoneHost) endNightInMenuProvider.overrideWithValue(true)],
  );
  await neutral(tester, fake, ['p1']);
  await openNight(tester);
  appContainer(tester).read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
  await tapVisible(tester, find.byKey(const Key('nightBumper')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await readyUp(tester, fake);
  await roundStarted(tester);
  // Play the round out: its clock owns the end.
  while (arenaSnapshot(tester).timeLeftMs! > 0) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  // The lobby shots run with the city life switch on so the map drift shows. Life never settles, so the lobby is opened
  // with fixed pumps instead of pumpAndSettle, and the two pictures are asserted to differ.
  Future<void> openLobbyWithLife(WidgetTester tester, Size size, {int players = 3}) async {
    await pumpLobby(
      tester,
      players: players,
      size: size,
      open: false,
      overrides: [cityLifeProvider.overrideWithValue(true)],
    );
    await tapVisible(tester, find.byKey(const Key('openPlay')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the map lobby on a phone host at 844x390, pictured with life on', (tester) async {
    await openLobbyWithLife(tester, const Size(844, 390));
    expect(find.byKey(lobbyKey), findsOneWidget);
    await _shot(tester, 'lobby-map-phone', folder: _folderC);
  });

  testWidgets('the crowded map lobby on a phone host at 844x390 with 8 players shows badges only, pictured', (
    tester,
  ) async {
    await openLobbyWithLife(tester, const Size(844, 390), players: 8);
    expect(find.byKey(lobbyKey), findsOneWidget);
    expect(find.text('Phone 1'), findsNothing, reason: 'badges only');
    await _shot(tester, 'lobby-map-phone-8', folder: _folderC);
  });

  testWidgets('the crowded map lobby at 1280x800 with the 8 longest names, pictured', (tester) async {
    const longNames = [
      'Alexandria',
      'Nightshade',
      'Bartholome',
      'Maximilian',
      'Dragonfire',
      'Strawberry',
      'Bellflower',
      'Moonstones',
    ];
    final fake = await pumpLobby(
      tester,
      players: 0,
      size: const Size(1280, 800),
      open: false,
      overrides: [cityLifeProvider.overrideWithValue(true)],
    );
    for (var i = 0; i < longNames.length; i++) {
      fake.state = withController(fake.state, phoneInfo('p${i + 1}', i + 1, name: longNames[i]));
    }
    fake.emit();
    await neutral(tester, fake, [for (var i = 0; i < longNames.length; i++) 'p${i + 1}']);
    await tapVisible(tester, find.byKey(const Key('openPlay')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(lobbyKey), findsOneWidget);
    for (final name in longNames) {
      expect(find.text(name), findsNothing, reason: 'badges only at 1280x800 too: $name');
    }
    await _shot(tester, 'lobby-map-tablet-8', folder: _folderC);
  });

  testWidgets('the map lobby at 1280x800: its three buttons are on screen, pictured at two moments', (tester) async {
    await openLobbyWithLife(tester, const Size(1280, 800));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(lobbyKey), findsOneWidget);
    for (final key in [lobbyStartKey, lobbySettingsKey, lobbyOtherGamesKey]) {
      expect(find.byKey(key), findsOneWidget);
      expectInsideView(tester, find.byKey(key));
    }
    final t0 = await _shot(tester, 'lobby-map-t0', folder: _folderC);
    for (var second = 0; second < 20; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    final t1 = await _shot(tester, 'lobby-map-t1', folder: _folderC);
    expect(t1, isNot(equals(t0)), reason: 'the map drifts, so the two moments differ');
  });

  testWidgets('the lobby footer at 1920x1080 with no player: the waiting label', (tester) async {
    await pumpLobby(tester, players: 0, size: const Size(1920, 1080));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1920, 1080);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(lobbyKey), findsOneWidget);
    await _shot(tester, 'lobby-footer-display-here');
  });

  testWidgets('the lobby footer at 1920x1080 with players joined: the start label', (tester) async {
    await pumpLobby(tester, size: const Size(1920, 1080));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1920, 1080);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(lobbyKey), findsOneWidget);
    await _shot(tester, 'lobby-footer-play-here');
  });

  testWidgets('the night setup screen scrolled to the Bolts section', (tester) async {
    await pumpHost(tester, screen: const NightSetupScreen(), size: const Size(960, 1600));
    await tester.scrollUntilVisible(find.byKey(const Key('boltsResetDefaults')), 300);
    expect(find.byKey(const Key('boltsResetDefaults')), findsOneWidget);
    await _shot(tester, 'bolts-section');
  });

  testWidgets('the Bumper Round results on a phone host: Next, and no End night in the bar', (tester) async {
    await _roundResults(tester, phoneHost: true);
    expect(find.byKey(const Key('next')), findsOneWidget);
    expect(find.byKey(const Key('endNight')), findsNothing);
    await _shot(tester, 'result-bar-phone-host');
  });

  testWidgets('the guide at 1280x800: card 1 of 4, then card 4 of 4', (tester) async {
    final pump = OpeningPump(4);
    await pump.open(tester, size: const Size(1280, 800));
    expect(find.descendant(of: find.byKey(const Key('openingCounter')), matching: find.text('1 of 4')), findsOneWidget);
    await _shot(tester, 'guide-card-1');
    for (var i = 0; i < 3; i++) {
      await pump.next(tester);
    }
    expect(find.descendant(of: find.byKey(const Key('openingCounter')), matching: find.text('4 of 4')), findsOneWidget);
    await _shot(tester, 'guide-card-4');
  });

  testWidgets('the short guide (the recap card) at 1280x800', (tester) async {
    final pump = OpeningPump(4, long: false);
    await pump.open(tester, size: const Size(1280, 800));
    expect(find.byKey(openingShortFrameKey), findsOneWidget);
    expect(find.byKey(const Key('openingCounter')), findsNothing);
    await _shot(tester, 'guide-recap');
  });

  testWidgets('the guide on a phone host at 844x390: card 1 of 4', (tester) async {
    final pump = OpeningPump(4, phone: true);
    await pump.open(tester, size: const Size(844, 390));
    expect(find.descendant(of: find.byKey(const Key('openingCounter')), matching: find.text('1 of 4')), findsOneWidget);
    await _shot(tester, 'guide-card-1-phone');
  });

  testWidgets('the night map at 1280x800 with several structures of every kind', (tester) async {
    final demo = cityDemoSnapshot(builtPerRoad: {for (var seat = 0; seat < 8; seat++) seat: 4});
    const kinds = StructureKind.values;
    final taken = <CityCell>{};
    final structures = <CityStructure>[];
    for (var i = 0; i < kinds.length * 2; i++) {
      final cell = structureCell(roadId: cityRoadIds[i % cityRoadIds.length], built: 2 + i ~/ 4, taken: taken)!;
      taken.add(cell);
      structures.add(CityStructure(ownerId: 'p${i % 4}', kind: kinds[i % kinds.length], cell: cell, round: 1 + i));
    }
    await pumpHost(
      tester,
      size: const Size(1280, 800),
      overrides: [cityLifeProvider.overrideWithValue(false)],
      screen: CityMapView(
        dusk: true,
        snapshot: CitySnapshot(
          board: demo.board,
          rules: demo.rules,
          tilesBuilt: demo.tilesBuilt,
          tokens: demo.tokens,
          bolts: demo.bolts,
          hasRoadworks: demo.hasRoadworks,
          structures: structures,
        ),
        colorOf: (id) =>
            id.length == 2 ? [Colors.red, Colors.blue, Colors.green, Colors.orange][int.parse(id[1])] : null,
      ),
    );
    expect(find.byType(CityMapView), findsOneWidget);
    await _shot(tester, 'structures-on-map');
  });

  testWidgets('the Bumper Round results on the TV: Next and End night, End night on the far side of the bar', (
    tester,
  ) async {
    await _roundResults(tester);
    expect(find.byKey(const Key('next')), findsOneWidget);
    expect(find.byKey(const Key('endNight')), findsOneWidget);
    final nextLeft = tester.getRect(find.byKey(const Key('next'))).left;
    final endLeft = tester.getRect(find.byKey(const Key('endNight'))).left;
    expect((endLeft - nextLeft).abs(), greaterThan(100));
    await _shot(tester, 'result-bar-tv');
  });
}
