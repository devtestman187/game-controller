import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/test_font.dart';

/// The host phone's own link to its TV is a loopback, but its client measures quiet time on the real clock while a test
/// pumps a fake one. A machine that stalls the test for a few real seconds between two pumps (a loaded `check -j 4`)
/// must not make the own client give up on the host and show the link banner (TB10 flake). Written before the fix.
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  testWidgets('a real-clock stall of 4.5 s does not drop the host phone\'s own link or show the banner', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(find.byKey(const Key('linkBanner')), findsNothing);
    expect(ownClientOf(host).snapshot.isConnected, isTrue);

    // A synchronous stall: no socket event is handled and no fake time passes while it lasts.
    sleep(const Duration(milliseconds: 4500));
    // Past one heartbeat interval (1 s) and past the first retry delay (250 ms).
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 500));

    final log = hostContainer(tester).read(party.logProvider);
    final drops = [
      for (final l in log.lines)
        if (l.message.contains('No heartbeat')) l.toString(),
    ];
    expect(drops, isEmpty, reason: 'the own client logged a heartbeat drop');
    expect(ownClientOf(host).snapshot.isConnected, isTrue, reason: 'the own client is still connected');
    expect(find.byKey(const Key('linkBanner')), findsNothing, reason: 'no link banner after the retry delay');
    await tester.runAsync(host.dispose);
  });
}
