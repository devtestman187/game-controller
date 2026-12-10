import 'package:controller/src/ui/choices_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart';

import 'support/host_app.dart';
import 'support/host_stop.dart';
import 'support/pump_app.dart';
import 'support/readability_probe.dart';
import 'support/test_font.dart';

/// The City Rush readability measuring test, phone half (slice 2b of the age-6 readability plan): the phone screens this
/// app mounts are drawn at 640x360 and 844x390 and every text on them is measured by the readability probe
/// (test/support/readability_probe.dart, a trimmed copy of party_host's): drawn size in logical px, lines, cut off,
/// overlaps. The table goes to `build/readability/table.md`.
///
/// Screens used: the remote phone's shop (three cards, one sold out, as remoteshop1a_phone_render_test.dart), the host
/// phone's City stop (the rail, before its menu opens) and the host menu (key partyMenu, as maphome_shots_test.dart).
///
/// [knownFailures] lists today's failing rows; the test fails on any failing row not listed, and on any listed key that
/// now passes (or has no row) with the message "remove KEY". A later slice that fixes a row removes its key; a listed row
/// that now passes shows "now passes" in the table. Each drawn copy of a text is its own row: copy n >= 2 of a text on one
/// screen and size ends in `|#n`. A text whose font size nothing resolves is a failing row with reason "font".
const notCovered = <String>[
  'the 1280x800 and 1920x1080 TV screens (party_host only)',
  'phone pixel ratio above 1 (the screens run at ratio 1)',
  'the join, connect and game screens of the phone controller (not City Rush screens)',
];

/// Exact keys (screen|size|text) of the rows that fail today.
const knownFailures = <String>{
  'phone-shop|640x360|Keep the Bolts 0 Bolts each Default',
  'phone-shop|640x360|A tower 3 Bolts each',
  'phone-shop|640x360|Lock in',
  'phone-shop|844x390|Keep the Bolts 0 Bolts each Default',
  'phone-shop|844x390|A tower 3 Bolts each',
  'phone-shop|844x390|Lock in',
};

const _sizes = <({Size device, String label})>[
  (device: Size(640, 360), label: '640x360'),
  (device: Size(844, 390), label: '844x390'),
];

/// How long the pick has left, in ms: enough that the countdown is still running.
const _pickEndsInMs = 12000;

const _save = ChoiceCard(id: 'save', title: 'Save +2', detail: 'Keep the Bolts', cost: 0);
const _build = ChoiceCard(id: 'build', title: 'Build', detail: 'A tower', cost: 3, maxCount: 3);
const _locked = ChoiceCard(id: 'gone', title: 'Sold out', enabled: false);

final _rows = <String, ReadabilityRow>{};

void _record(Iterable<ReadabilityRow> rows) {
  for (final row in rows) {
    _rows.putIfAbsent(row.key, () => row);
  }
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  for (final size in _sizes) {
    testWidgets('phone-shop at ${size.label}', (tester) async {
      final app = await pumpApp(tester, paired: true, screen: size.device);
      app.client.emit(connected);
      await settle(tester);
      app.client.choicesRound(
        const ChoicesMessage(
          round: 4,
          title: 'What now?',
          cards: [_save, _build, _locked],
          endsInMs: _pickEndsInMs,
          defaultId: 'save',
          currency: 'Bolts',
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(ChoicesOverlay), findsOneWidget);
      _record(probeReadability(tester, screen: 'phone-shop', size: size.label));
      // A shop that scrolls shows the cards it cut off after one drag.
      final scrollable = find.descendant(of: find.byType(ChoicesOverlay), matching: find.byType(Scrollable));
      if (scrollable.evaluate().isNotEmpty) {
        await tester.drag(scrollable.first, const Offset(-2000, -2000), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 300));
        _record(probeReadability(tester, screen: 'phone-shop', size: size.label));
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
      tester.takeException();
    });

    testWidgets('host-stop and host-menu at ${size.label}', (tester) async {
      await pumpHostApp(tester, screen: size.device);
      final host = await hostAtStop(tester);
      final railRows = probeReadability(tester, screen: 'host-stop', size: size.label);
      _record(railRows);
      await tester.tap(find.byKey(const Key('railDots')));
      await settle(tester);
      expect(find.byKey(const Key('partyMenu')), findsOneWidget);
      // The rail stays drawn under the menu's barrier: its texts are measured on host-stop only.
      _record(
        probeReadability(
          tester,
          screen: 'host-menu',
          size: size.label,
          covered: {for (final row in railRows) row.text},
        ),
      );
      hostContainer(tester).read(party.partyNightProvider.notifier).end();
      await settle(tester);
      await tester.runAsync(host.dispose);
      tester.takeException();
    });
  }

  test('the table: every failing row is a known failure', () {
    final rows = _rows.values.toList();
    final table = readabilityTable(rows, knownFailures, notCovered);
    writeReadabilityFile('build/readability/table.md', table);
    if (knownFailures.isEmpty) {
      writeReadabilityFile('build/readability/failing-keys.txt', readabilityKeyLiterals(rows));
    }
    final unlisted = [
      for (final r in rows)
        if (!r.passes && !knownFailures.contains(r.key)) r.key,
    ];
    expect(rows, isNotEmpty);
    writeReadabilityFile(
      'build/readability/unlisted-keys.txt',
      readabilityKeyLiterals([
        for (final r in rows)
          if (!r.passes && !knownFailures.contains(r.key)) r,
      ]),
    );
    expect(unlisted, isEmpty, reason: '${unlisted.length} of ${rows.length} rows fail and are not in knownFailures');
    final stale = staleKnownKeys(rows, knownFailures);
    expect(stale, isEmpty, reason: stale.map((k) => 'remove $k').join('\n'));
  });
}
