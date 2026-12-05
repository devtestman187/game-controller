import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/opening_seen_setting.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/host_harness.dart';
import 'systest/opening_support.dart';

/// opening1a slice 7: the "seen" flag, the "Show the intro" switch that overrides it, and the switch's row on the
/// night setup screen.
void main() {
  Future<ProviderContainer> container(Map<String, Object> initial) async {
    SharedPreferences.setMockInitialValues(initial);
    final prefs = await SharedPreferences.getInstance();
    final made = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(made.dispose);
    return made;
  }

  group('opening1a: the seen flag and the switch', () {
    test('both start off, and the keys are the documented ones', () async {
      final c = await container({});
      expect(openingLongSeenKey, 'opening.longSeen');
      expect(openingLongSeenKey, openingSeenKey);
      expect(c.read(openingLongSeenProvider), isFalse);
      expect(c.read(showIntroProvider), isFalse);
      expect(c.read(openingIsLongProvider), isTrue, reason: 'a device that has not seen the long version gets it');
    });

    test('seen is saved, and then the short version plays; the switch brings the long one back', () async {
      final c = await container({});
      c.read(openingLongSeenProvider.notifier).set(true);
      expect(c.read(prefsProvider).getBool(openingSeenKey), isTrue);
      expect(c.read(openingIsLongProvider), isFalse);

      c.read(showIntroProvider.notifier).set(true);
      expect(c.read(prefsProvider).getBool(showIntroPrefKey), isTrue);
      expect(c.read(openingIsLongProvider), isTrue);
    });

    test('a saved flag is read back on a new start', () async {
      final c = await container({openingSeenKey: true, showIntroPrefKey: true});
      expect(c.read(openingLongSeenProvider), isTrue);
      expect(c.read(showIntroProvider), isTrue);
    });

    testWidgets('the setup screen has a Show the intro switch on its first screenful, and it saves', (tester) async {
      await pumpHost(tester, screen: const NightSetupScreen());
      final row = find.byKey(const Key('nightShowIntro'));
      expect(row, findsOneWidget, reason: 'built and on screen without scrolling');
      expect(tester.widget<SwitchListTile>(row).value, isFalse);

      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(row).value, isTrue);
      expect(app(tester).read(showIntroProvider), isTrue);
    });
  });
}
