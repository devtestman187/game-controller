import 'package:connection/connection.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:test_game/test_game.dart';

import 'support/host_app.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 P2: the large-text check. At 852x393 (the test app's default screen) and the system's text at 1.3 and 2.0 times, the joined menu, the host menu
/// (its code row), the link banner (both kinds) and the start card's code pill raise no overflow, and their key rows stay
/// on the screen.

const _scales = [1.3, 2.0];

Finder _k(String key) => find.byKey(Key(key));

/// The client state of a host phone's own player, which a test can hold at a state of its own.
class _HeldLink extends ClientStateNotifier {
  static _HeldLink? last;
  ClientSnapshot? _held;

  @override
  ClientSnapshot build() {
    last = this;
    final client = ref.watch(clientProvider);
    final sub = client.changes.listen((s) {
      if (_held == null) state = s;
    });
    ref.onDispose(sub.cancel);
    return client.snapshot;
  }

  void hold(ClientSnapshot? s) {
    _held = s;
    state = s ?? ref.read(clientProvider).snapshot;
  }
}

/// Sets the system text scale for this test; the platform value is put back when the test ends.
void _scaleText(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Each of [keys] is drawn, and entirely on the screen.
void _expectOnScreen(WidgetTester tester, List<String> keys) {
  const screen = Rect.fromLTWH(0, 0, 852, 393);
  for (final key in keys) {
    expect(_k(key), findsOneWidget, reason: '$key is drawn');
    final rect = tester.getRect(_k(key));
    expect(
      screen.contains(rect.topLeft) && screen.contains(rect.bottomRight),
      isTrue,
      reason: '$key $rect is on screen',
    );
  }
  expect(tester.takeException(), isNull, reason: 'no overflow');
}

/// A joined phone in a timed round (Round 2 of 5, 0:42 left).
Future<TestApp> _timedRound(WidgetTester tester) async {
  final app = await pumpApp(tester, paired: true);
  app.client.emit(connected);
  await settle(tester);
  app.client.nowMs = 1000;
  app.client.viewStart(
    ViewStartMessage(
      game: arenaModule.id,
      snapshotVersion: arenaModule.snapshotVersion,
      setup: arenaSetup,
      hz: 60,
      round: 2,
      rounds: 5,
    ),
  );
  await settle(tester);
  app.client.viewFrame(FrameMessage(n: 1, atMs: 2000, snapshot: arena.toJson(), timeLeftMs: 42000));
  await settle(tester);
  return app;
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  for (final scale in _scales) {
    group('text at $scale times', () {
      testWidgets('the joined menu', (tester) async {
        _scaleText(tester, scale);
        await _timedRound(tester);
        await tester.tap(_k('floatingDots'));
        await settle(tester);
        _expectOnScreen(tester, ['partyMenu', 'partyMenuTv', 'partyMenuMode']);
      });

      testWidgets('the host menu and its code row', (tester) async {
        _scaleText(tester, scale);
        await pumpHostApp(tester);
        final host = await enterHostMode(tester);
        expect(tester.takeException(), isNull, reason: 'the picker at this scale');
        await tester.tap(_k('floatingDots'));
        await settle(tester);
        _expectOnScreen(tester, ['partyMenu', 'partyMenuCode']);
        await tester.runAsync(host.dispose);
      });

      testWidgets('the joined phone\'s link banner and its Retry now', (tester) async {
        _scaleText(tester, scale);
        final app = await _timedRound(tester);
        app.client.emit(connected.reconnecting(attempt: 3));
        await settle(tester);
        _expectOnScreen(tester, ['linkBanner', 'linkRetryNow']);
        expect(find.textContaining('Connection lost'), findsOneWidget);
      });

      testWidgets('the host phone\'s "Thumb Party TV link lost" banner', (tester) async {
        _scaleText(tester, scale);
        await pumpHostApp(tester, extra: [clientStateProvider.overrideWith(_HeldLink.new)]);
        final host = await soloRound(tester);
        _HeldLink.last!.hold(connected.reconnecting(attempt: 2));
        await settle(tester);
        _expectOnScreen(tester, ['linkBanner']);
        expect(find.textContaining('Thumb Party TV link lost'), findsOneWidget);
        _HeldLink.last!.hold(null);
        await settle(tester);
        await tester.runAsync(host.dispose);
      });

      testWidgets('the start card\'s code pill', (tester) async {
        _scaleText(tester, scale);
        await pumpHostApp(tester);
        final host = await enterHostMode(tester);
        await tester.tap(_k('pickPartyNight'));
        await untilShown(tester, _k('nightStartCode'), 'The start card\'s code pill');
        await settle(tester);
        _expectOnScreen(tester, ['nightStartCode']);
        expect(
          find.descendant(of: _k('nightStartCode'), matching: find.text(host.service.state.host.pairingCode)),
          findsOneWidget,
        );
        await tester.runAsync(host.dispose);
      });
    });
  }
}
