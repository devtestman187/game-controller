import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:rally_game/rally_game.dart' show RallyArt, RallyArtScope;

import 'support/joined.dart';
import 'support/pump_app.dart';

/// The joined view mounts the Rally art scope above the game (Rally restyle A1c): the phone's own New look switch
/// ('look.newHouses' in this phone's prefs) hands the art to the viewer below, and off hands it none.

/// A one-entry manifest of version 2 (whole numbers, equal anchor + offset) for a City prop Rally never draws, so the
/// loader reads it (tilePx 384 identifies it) and decodes nothing.
const _manifest =
    '{"version":2,"tilePx":384,"sets":{'
    '"day":{"post":{"file":"post.png","anchorX":2,"anchorY":4,"offsetX":0,"offsetY":0}},'
    '"night":{"post":{"file":"post.png","anchorX":2,"anchorY":4,"offsetX":0,"offsetY":0}}}}';

/// A version 2 manifest with empty day and night sets, for the car and item manifests. Their groups decode every key
/// they hold, so these load with no entries.
const _emptySets = '{"version":2,"tilePx":384,"sets":{"day":{},"night":{}}}';

/// The art scope the game's view sees: the one above the Arena the joined view draws.
RallyArt? _artBelowMount(WidgetTester tester) => RallyArtScope.maybeOf(tester.element(find.byKey(const Key('arena'))));

Future<void> _pumpJoined(WidgetTester tester, {required bool newLook}) async {
  // loadRallyArt reads the scenery, car and item manifests through the same readText. Only the scenery manifest gets
  // the 'post' fixture: Rally decodes only its own scenery keys, so that entry decodes no image. The car and item
  // groups decode every key, so a 'post' entry there would reach the throwing decode; they get empty sets instead.
  final art = await party.loadRallyArt(
    readText: (path) async => path.contains('cars/') || path.contains('items/') ? _emptySets : _manifest,
    decode: (_) => throw StateError('no decode'),
  );
  final saved = {'statsConsent': true, if (newLook) 'look.newHouses': true};
  final app = await pumpApp(
    tester,
    paired: true,
    saved: saved,
    extra: [party.rallyArtLoaderProvider.overrideWithValue(() async => art)],
  );
  app.client.emit(connected);
  await settle(tester);
  app.client.nowMs = 1000;
  app.client.viewStart(arenaStart());
  await settle(tester);
  app.client.viewFrame(arenaFrame(0));
  await settle(tester);
  await settle(tester);
}

void main() {
  testWidgets('the phone\'s New look on: the game below the mount sees the loaded art', (tester) async {
    await _pumpJoined(tester, newLook: true);
    expect(find.byKey(const Key('arena')), findsOneWidget);
    final art = _artBelowMount(tester);
    expect(art, isNotNull, reason: 'the scope holds the art once it has loaded');
    expect(art!.scenery.tilePx, 384, reason: 'the art the injected loader returned');
  });

  testWidgets('the phone\'s New look off: the scope holds no art', (tester) async {
    await _pumpJoined(tester, newLook: false);
    expect(find.byKey(const Key('arena')), findsOneWidget);
    expect(_artBelowMount(tester), isNull, reason: 'off is today\'s board');
    expect(
      tester.widgetList(find.byType(RallyArtScope)),
      isNotEmpty,
      reason: 'the scope is mounted even when it holds none',
    );
  });
}
