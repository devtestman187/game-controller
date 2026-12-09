import 'dart:ui' show AccessibilityFeatures;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';

import '../../support/lobby_harness.dart';
import '../../systest/opening_support.dart';

/// startseq slice 4b, part B: when the opening starts from the map lobby, a token that moved glides from its lobby Plaza
/// spot to its start-road spot over 0.5 s; under reduced motion it is on its start road at once.
void main() {
  const ids = ['p1', 'p2', 'p3'];

  CityOverlayPainter painterIn(WidgetTester tester, Finder within) {
    final paints = find.descendant(
      of: within,
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CityOverlayPainter),
    );
    return tester.widget<CustomPaint>(paints.first).painter! as CityOverlayPainter;
  }

  /// Where each token's foot is, in board units: the stage's origin and unit taken off, so two maps of different sizes
  /// can be compared.
  Map<String, Offset> feet(CityOverlayPainter painter) {
    final stage = painter.layout.stage;
    return {
      for (final token in painter.scene.tokens) token.playerId: (painter.tokenFoot(token) - stage.origin) / stage.unit,
    };
  }

  /// The foot of each token at its start road's first tile, in board units.
  Map<String, Offset> startSpots(CityOverlayPainter painter) {
    final stage = painter.layout.stage;
    return {
      for (final token in painter.scene.tokens)
        token.playerId: (stage.centreOf(cityRoadCells[token.roadId]![0]) - stage.origin) / stage.unit,
    };
  }

  Future<Map<String, Offset>> lobbyFeet(WidgetTester tester) async {
    await pumpLobby(tester, saved: cityRushNight);
    await tester.pump(const Duration(seconds: 1));
    final lobby = feet(painterIn(tester, find.byKey(const Key('lobbyMap'))));
    expect(lobby.keys, ids);
    return lobby;
  }

  /// Taps Start and runs only microtasks (no time) until the opening is built, so its clock is at 0.
  Future<void> startAndFindOpening(WidgetTester tester) async {
    await tester.tap(find.byKey(lobbyStartKey));
    for (var i = 0; i < 20 && find.byKey(openingScreenKey).evaluate().isEmpty; i++) {
      await tester.pump();
    }
    expect(find.byKey(openingScreenKey), findsOneWidget);
  }

  Finder openingMap() => find.descendant(of: find.byKey(openingScreenKey), matching: find.byType(CityMapView));

  testWidgets('the opening starts where the lobby ended, glides in 0.5 s and ends on the start roads', (tester) async {
    final lobby = await lobbyFeet(tester);
    await startAndFindOpening(tester);

    final first = painterIn(tester, openingMap());
    final end = startSpots(first);
    for (final id in ids) {
      expect((lobby[id]! - end[id]!).distance, greaterThan(1), reason: '$id moved: the spot is not the start road');
      expect((feet(first)[id]! - lobby[id]!).distance, closeTo(0, 1e-6), reason: '$id starts on its Plaza spot');
    }

    await tester.pump(const Duration(milliseconds: 250));
    final middle = feet(painterIn(tester, openingMap()));
    for (final id in ids) {
      final whole = (end[id]! - lobby[id]!).distance;
      final done = (middle[id]! - lobby[id]!).distance;
      expect(done, greaterThan(0.05 * whole), reason: '$id has left the Plaza spot at 0.25 s');
      expect(done, lessThan(0.95 * whole), reason: '$id has not reached the start road at 0.25 s');
    }

    await tester.pump(const Duration(milliseconds: 350));
    final last = feet(painterIn(tester, openingMap()));
    for (final id in ids) {
      expect((last[id]! - end[id]!).distance, closeTo(0, 1e-6), reason: '$id is on its start road after 0.5 s');
    }
  });

  testWidgets('under reduced motion the tokens are on their start roads in the first frame', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const _Calm();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final lobby = await lobbyFeet(tester);
    await startAndFindOpening(tester);

    final first = painterIn(tester, openingMap());
    final end = startSpots(first);
    final now = feet(first);
    for (final id in ids) {
      expect((lobby[id]! - end[id]!).distance, greaterThan(1), reason: '$id has a start road away from the Plaza');
      expect((now[id]! - end[id]!).distance, closeTo(0, 1e-6), reason: '$id cuts to its start road at t=0');
    }
  });
}

class _Calm implements AccessibilityFeatures {
  const _Calm();

  @override
  bool get disableAnimations => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => false;
}
