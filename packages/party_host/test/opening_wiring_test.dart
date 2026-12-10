import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/night/city_night_provider.dart';

import 'support/host_harness.dart';
import 'systest/opening_support.dart';

/// Presses Next on the four cards of the long opening, which ends it as seen; time alone never does.
Future<void> _nextThroughAllCards(WidgetTester tester) async {
  for (var card = 0; card < 4; card++) {
    await tester.tap(find.byKey(const Key('openingNext')));
    await tester.pump(const Duration(milliseconds: 250));
  }
  await elapseS(tester, 1);
}

/// The text the openingCounter pill shows ("1 of 4" on the first card), read from its own Text.
String _openingCounter(WidgetTester tester) {
  final texts = tester
      .widgetList<Text>(find.descendant(of: find.byKey(const Key('openingCounter')), matching: find.byType(Text)))
      .toList();
  expect(texts, hasLength(1), reason: 'the counter has one Text');
  return texts.single.data ?? '';
}

/// opening1a slice 7: what the wiring around the opening does that the system cases do not name: the City music on
/// the opening (and only from "Start the night"), a slow sound load, the lobby hold, and the night's own state.
void main() {
  group('opening1a: audio and state around the opening', () {
    testWidgets('the City audio is not read before Start the night', (tester) async {
      final rig = await openOpeningNight(tester);

      expect(app(tester).exists(cityAudioProvider), isFalse, reason: 'nothing reads the City audio on the start card');
      expect(rig.backend.loaded, isEmpty, reason: 'nothing is loaded yet');

      await startAndSeeOpening(tester);
      expect(app(tester).exists(cityAudioProvider), isTrue, reason: 'the opening reads it');
      expect(rig.backend.loaded, isNotEmpty, reason: 'and loads the stems');
    });

    testWidgets('the theme starts on open, the lobby is silent, and at the end the theme stops and the lobby returns', (
      tester,
    ) async {
      final rig = await openOpeningNight(tester);
      expect(sounds.loop, 'lobby');
      await startAndSeeOpening(tester);
      await elapseS(tester, 2);

      expect(rig.backend.starts, hasLength(1), reason: 'the theme starts once');
      expect(sounds.loop, isNull, reason: 'the lobby loop is held silent');
      expect(rig.backend.stopped, isEmpty, reason: 'the theme plays through the opening');

      await _nextThroughAllCards(tester);
      expectGameOneOpen(tester);
      expect(rig.backend.stopped, isNotEmpty, reason: 'the theme is stopped (with its fade) when the opening ends');
      expect(rig.backend.stopFades.last, const Duration(seconds: 1), reason: 'with no map under it, over 1 s');
      await backOutToStartCard(tester);
      expect(sounds.loop, 'lobby', reason: 'the opening let go of its hold, once');
    });

    testWidgets('Skip stops the theme and lets the lobby go too', (tester) async {
      final rig = await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      await elapseS(tester, 3);
      await tapSkip(tester);

      expectGameOneOpen(tester);
      expect(rig.backend.stopped, isNotEmpty, reason: 'the theme is stopped on a skip');
      await backOutToStartCard(tester);
      expect(sounds.loop, 'lobby');
    });

    testWidgets('a slow load does not throw and the hold is still released once', (tester) async {
      final gate = Completer<void>();
      final rig = await openOpeningNight(tester);
      rig.backend.loadGate = gate.future;
      await startAndSeeOpening(tester);
      await _nextThroughAllCards(tester);

      expect(tester.takeException(), isNull, reason: 'a load still running when the opening ends is not an error');
      expectGameOneOpen(tester);
      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      await backOutToStartCard(tester);
      expect(sounds.loop, 'lobby', reason: 'the hold is released even though the music never loaded in time');
    });

    testWidgets('the City night is the same before and after the opening', (tester) async {
      await openOpeningNight(tester);
      await tapBumper(tester);
      final night = app(tester).read(cityNightProvider)!;
      final before = citySnapshot(night);
      final json = night.toJson().toString();

      await _nextThroughAllCards(tester);
      expectGameOneOpen(tester);

      final after = citySnapshot(app(tester).read(cityNightProvider)!);
      expect(app(tester).read(cityNightProvider)!.toJson().toString(), json);
      expect(after.tilesBuilt, before.tilesBuilt);
      expect(after.hasRoadworks, before.hasRoadworks);
      expect(
        [for (final t in after.tokens) (t.playerId, t.roadId, t.tilePosition)],
        [for (final t in before.tokens) (t.playerId, t.roadId, t.tilePosition)],
      );
      for (final id in night.playerIds) {
        expect(after.bolts!.of(id), before.bolts!.of(id), reason: 'Bolts of $id');
      }
    });
  });

  group('Polish C3: held keys on the guide', () {
    testWidgets('a held Enter (down, repeats, up) advances exactly one card', (tester) async {
      await openOpeningNight(tester);
      await startAndSeeOpening(tester);
      expect(_openingCounter(tester), '1 of 4', reason: 'the opening starts on card 1');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      for (var repeat = 0; repeat < 5; repeat++) {
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
        await tester.pump();
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(_openingCounter(tester), '2 of 4', reason: 'a held Enter moves one card, not one per repeat');
    });
  });
}
