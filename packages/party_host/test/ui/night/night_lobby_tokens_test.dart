import 'dart:ui' show AccessibilityFeatures;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/ui/night/night_lobby_tokens.dart';

import '../../support/host_harness.dart' show tapVisible;
import '../../support/lobby_harness.dart';

/// startseq slice 4a: a joining player's token falls onto its Plaza spot in 0.4 s with a small bounce, and a leaving
/// player's token lifts away in 0.4 s; under reduced motion both just happen.
void main() {
  group('lobbyTokenRise', () {
    test('a drop starts high, ends on the spot at 0.4 s, and bounces up a little before it settles', () {
      expect(lobbyDropRise(0), 6.0, reason: 'starts six head radii up');
      expect(lobbyDropRise(1), 0.0, reason: 'ends standing');
      final samples = [for (var i = 0; i <= 20; i++) lobbyDropRise(i / 20)];
      expect(samples.every((r) => r >= 0), isTrue, reason: 'never goes below the spot');
      final firstTouch = samples.indexWhere((r) => r < 1e-9);
      expect(firstTouch, inInclusiveRange(1, 19), reason: 'touches down before the end');
      expect(samples.skip(firstTouch).any((r) => r > 0.01), isTrue, reason: 'a small bounce after the first touch');
      expect(samples.skip(firstTouch).reduce((a, b) => a > b ? a : b), lessThan(1.0), reason: 'the bounce is small');
    });

    test('a lift goes from standing to six head radii up', () {
      expect(lobbyLiftRise(0), 0.0);
      expect(lobbyLiftRise(1), 6.0);
      expect(lobbyLiftRise(0.5), inExclusiveRange(0.0, 6.0));
    });

    test('both last 0.4 s', () {
      expect(lobbyTokenSeconds, 0.4);
    });
  });

  group('in the lobby', () {
    Map<String, double> rises(WidgetTester tester) =>
        tester.widget<CityMapView>(find.byKey(const Key('lobbyMap'))).tokenRise;

    testWidgets('a joining token is up in the air at first and on its spot after 0.4 s', (tester) async {
      final fake = await pumpLobby(tester, players: 0);
      await joinPhones(tester, fake, 1);
      await tester.pump(const Duration(milliseconds: 100));
      expect(rises(tester)['p1'], greaterThan(0), reason: 'still falling at 0.1 s');
      await tester.pump(const Duration(milliseconds: 500));
      expect(rises(tester)['p1'] ?? 0, 0, reason: 'standing at 0.6 s');
    });

    testWidgets('a leaving token lifts, then is gone after 0.4 s', (tester) async {
      final fake = await pumpLobby(tester, players: 2);
      await tester.pump(const Duration(seconds: 1));
      fake.removeController('p2');
      fake.emit();
      await tester.pump();
      // The motion's ticker counts from its first frame, so one frame passes before the 0.2 s.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 200));
      final during = tester.widget<CityMapView>(find.byKey(const Key('lobbyMap')));
      expect(during.snapshot.tokens.map((t) => t.playerId), ['p1', 'p2'], reason: 'p2 is still lifting away');
      expect(during.tokenRise['p2'], greaterThan(0));
      await tester.pump(const Duration(milliseconds: 500));
      final after = tester.widget<CityMapView>(find.byKey(const Key('lobbyMap')));
      expect(after.snapshot.tokens.map((t) => t.playerId), ['p1']);
    });

    testWidgets('under reduced motion a token appears and vanishes at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const _Calm();
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final fake = await pumpLobby(tester, players: 0);
      await joinPhones(tester, fake, 1);
      await tester.pump(const Duration(milliseconds: 16));
      expect(rises(tester), isEmpty);
      expect(tester.widget<CityMapView>(find.byKey(const Key('lobbyMap'))).snapshot.tokens, hasLength(1));
      fake.removeController('p1');
      fake.emit();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.widget<CityMapView>(find.byKey(const Key('lobbyMap'))).snapshot.tokens, isEmpty);
    });
  });

  group('the map drift with the life switch on', () {
    Offset driftOffset(WidgetTester tester) {
      final transform = tester.widget<Transform>(
        find.ancestor(of: find.byKey(const Key('lobbyMap')), matching: find.byType(Transform)).first,
      );
      final translation = transform.transform.getTranslation();
      return Offset(translation.x, translation.y);
    }

    /// Opens the lobby with the life switch on, and Effects off when [effects] is false. Frames run by pump, not
    /// pumpAndSettle, since a drift that runs never settles.
    Future<void> openLive(WidgetTester tester, {bool effects = true}) async {
      await pumpLobby(
        tester,
        players: 2,
        open: false,
        overrides: [
          cityLifeProvider.overrideWithValue(true),
          if (!effects) lookSettingsProvider.overrideWith(_EffectsOff.new),
        ],
      );
      await tapVisible(tester, find.byKey(const Key('openPlay')));
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('effects on and motion on: the drift moves the map after a second', (tester) async {
      await openLive(tester);
      await tester.pump();
      final start = driftOffset(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(driftOffset(tester), isNot(start), reason: 'the map drifts');
    });

    testWidgets('Effects off freezes the drift: the same offset at t and t + 1 s, and no ticker runs', (tester) async {
      await openLive(tester, effects: false);
      await tester.pump();
      final start = driftOffset(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(driftOffset(tester), start, reason: 'the map holds still');
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('Effects off keeps the seat rise: the drift stays 0 while a joining token still falls', (tester) async {
      // The rise is a seating cue, not a light effect, so only reduced motion (not Effects) turns it off.
      final fake = await pumpLobby(
        tester,
        players: 0,
        open: false,
        overrides: [cityLifeProvider.overrideWithValue(true), lookSettingsProvider.overrideWith(_EffectsOff.new)],
      );
      await tapVisible(tester, find.byKey(const Key('openPlay')));
      await tester.pump(const Duration(milliseconds: 500));
      await joinPhones(tester, fake, 1);
      await tester.pump(const Duration(milliseconds: 100));
      final start = driftOffset(tester);
      expect(
        tester.widget<CityMapView>(find.byKey(const Key('lobbyMap'))).tokenRise['p1'],
        greaterThan(0),
        reason: 'still falling at 0.1 s',
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(driftOffset(tester), start, reason: 'the map holds still');
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.widget<CityMapView>(find.byKey(const Key('lobbyMap'))).tokenRise['p1'] ?? 0, 0);
    });

    testWidgets('calm freezes the drift: the same offset at t and t + 1 s', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const _Calm();
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await openLive(tester);
      await tester.pump();
      final start = driftOffset(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(driftOffset(tester), start, reason: 'the map holds still');
    });
  });
}

final class _EffectsOff extends LookSettingsNotifier {
  @override
  LookSettings build() => const LookSettings(effects: false);
}

class _Calm implements AccessibilityFeatures {
  const _Calm();

  @override
  bool get disableAnimations => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => false;
}
