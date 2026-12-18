import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import 'support/host_harness.dart';

/// The host's music while the Godot map home is in front (M17 godot-phone): Godot's activity takes the app's window, so
/// the app reports hidden and paused, but the host counts as present, so the music plays on under the 3D map home as
/// it does under the 2D one. A real hide, with Godot not in front, still stops it.
void main() {
  Future<void> openPicker(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('openPlay')));
    await tester.pumpAndSettle();
  }

  void hide(WidgetTester tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  void show(WidgetTester tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  testWidgets('hidden while Godot is in front keeps the music playing', (tester) async {
    var inFront = true;
    await pumpHost(
      tester,
      screen: const StubHome(),
      overrides: [hostGodotInFrontProvider.overrideWithValue(() => inFront)],
    );
    restoreLifecycle(tester);
    await openPicker(tester);
    expect(sounds.loop, 'lobby');
    expect(sounds.loopStarts, ['lobby']);

    hide(tester);
    await tester.pump();
    expect(sounds.loop, 'lobby', reason: 'Godot in front counts as shown: no stop');

    show(tester);
    await tester.pump();
    expect(sounds.loop, 'lobby');
    expect(sounds.loopStarts, ['lobby'], reason: 'no restart either');

    // The next hide is a real one: Godot is not in front now.
    inFront = false;
    hide(tester);
    await tester.pump();
    expect(sounds.loop, isNull, reason: 'a real hide still stops the music');
    show(tester);
    await tester.pump();
    expect(sounds.loop, 'lobby');
  });

  testWidgets('with no Godot seam the default counts nothing in front: a hide stops the music', (tester) async {
    await pumpHost(tester, screen: const StubHome());
    restoreLifecycle(tester);
    await openPicker(tester);
    expect(sounds.loop, 'lobby');
    expect(
      ProviderScope.containerOf(tester.element(find.byType(GamesScreen))).read(hostGodotInFrontProvider)(),
      isFalse,
    );

    hide(tester);
    await tester.pump();
    expect(sounds.loop, isNull);
    show(tester);
    await tester.pump();
  });
}
