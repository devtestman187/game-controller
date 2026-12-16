import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;

import 'support/all_looks.dart';
import 'support/night_harness.dart';
import 'support/toy_fonts.dart';

/// The Wind-Up Rally's first row chip and the drift chip, by their keys: a row a Rally night shows.
const _rallyKeys = [Key('setupRallyLaps-3'), Key('setupRallyDrift-normal')];

/// The easiest row's first chip: a row every night shows, Rally or not.
final _rangeKey = Key('setupEasiest-${Level.values.first.name}');

/// [NightGameRows] alone in a tall frame, with Wind-Up Rally offered on the host or not.
Future<void> _pump(WidgetTester tester, {required bool rallyOffered, required NightSettings settings}) async {
  await pumpHostLook(
    tester,
    HostLook.values.first,
    screen: ListView(children: const [NightGameRows()]),
    size: const Size(960, 4000),
    framed: true,
    overrides: [rallyOfferedProvider.overrideWithValue(rallyOffered)],
  );
  appContainer(tester).read(nightSettingsProvider.notifier).update(settings);
  await tester.pump();
}

void main() {
  setUpAll(loadLookFonts);

  testWidgets('NightGameRows shows the Rally rows when the pool names Wind-Up Rally', (tester) async {
    await _pump(tester, rallyOffered: true, settings: const NightSettings().copyWith(pool: {'windUpRally'}));
    for (final key in _rallyKeys) {
      expect(find.byKey(key), findsOneWidget, reason: '$key shows with Rally in the pool');
    }
    expect(find.byKey(_rangeKey), findsOneWidget, reason: 'the easiest row shows too');
  });

  testWidgets('NightGameRows hides the Rally rows when the pool does not name Wind-Up Rally', (tester) async {
    await _pump(tester, rallyOffered: true, settings: const NightSettings());
    for (final key in _rallyKeys) {
      expect(find.byKey(key), findsNothing, reason: '$key is hidden without Rally in the pool');
    }
    expect(find.byKey(_rangeKey), findsOneWidget, reason: 'the easiest row shows without Rally');
  });
}
