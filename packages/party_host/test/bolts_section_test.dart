import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/bolts_setting.dart';

import 'support/host_harness.dart';
import 'systest/opening_support.dart';

/// polish A5b: the Bolts section of the host settings: defaults shown, steppers that stop at their bounds, and reset.
void main() {
  Future<void> open(WidgetTester tester) async {
    await pumpHost(tester, screen: const NightSetupScreen(), size: const Size(960, 1600));
    await tester.scrollUntilVisible(find.byKey(const Key('boltsResetDefaults')), 300);
    await tester.pumpAndSettle();
  }

  ProviderContainer state(WidgetTester tester) => app(tester);

  String shown(String key) => (find.byKey(Key(key)).evaluate().single.widget as Text).data!;

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, String key) => tester.widget<HostButton>(find.byKey(Key(key))).onPressed != null;

  testWidgets('shows the standard values', (tester) async {
    await open(tester);
    expect(find.text('Bolts'), findsOneWidget);
    expect(shown('boltsBuildCostValue'), '3');
    expect(shown('boltsSaveBonusValue'), '2');
    final places = [for (var p = 1; p <= 8; p++) shown('boltsPlace${p}Value')];
    expect(places, ['5', '3', '2', '1', '1', '1', '1', '1']);
  });

  testWidgets('plus and minus change the stored value', (tester) async {
    await open(tester);
    await tapKey(tester, 'boltsBuildCostPlus');
    expect(state(tester).read(boltsSettingsProvider).shownBuildCost, 4);
    expect(shown('boltsBuildCostValue'), '4');
    await tapKey(tester, 'boltsBuildCostMinus');
    await tapKey(tester, 'boltsBuildCostMinus');
    expect(state(tester).read(boltsSettingsProvider).shownBuildCost, 2);
    await tapKey(tester, 'boltsSaveBonusPlus');
    expect(state(tester).read(boltsSettingsProvider).saveBonus, 3);
    await tapKey(tester, 'boltsPlace3Plus');
    expect(state(tester).read(boltsSettingsProvider).placeBolts[2], 3);
    expect(shown('boltsPlace3Value'), '3');
  });

  testWidgets('steppers stop at their bounds', (tester) async {
    await open(tester);
    final container = state(tester);
    container.read(boltsSettingsProvider.notifier).setBuildCost(10);
    container.read(boltsSettingsProvider.notifier).setSaveBonus(0);
    container.read(boltsSettingsProvider.notifier).setPlaceBolts(1, 0);
    container.read(boltsSettingsProvider.notifier).setPlaceBolts(2, 10);
    await tester.pumpAndSettle();
    expect(enabled(tester, 'boltsBuildCostPlus'), isFalse);
    expect(enabled(tester, 'boltsBuildCostMinus'), isTrue);
    expect(enabled(tester, 'boltsSaveBonusMinus'), isFalse);
    expect(enabled(tester, 'boltsSaveBonusPlus'), isTrue);
    expect(enabled(tester, 'boltsPlace1Minus'), isFalse);
    expect(enabled(tester, 'boltsPlace2Plus'), isFalse);
    container.read(boltsSettingsProvider.notifier).setBuildCost(1);
    container.read(boltsSettingsProvider.notifier).setSaveBonus(5);
    await tester.pumpAndSettle();
    expect(enabled(tester, 'boltsBuildCostMinus'), isFalse);
    expect(enabled(tester, 'boltsSaveBonusPlus'), isFalse);
  });

  testWidgets('reset restores the defaults', (tester) async {
    await open(tester);
    await tapKey(tester, 'boltsBuildCostPlus');
    await tapKey(tester, 'boltsSaveBonusPlus');
    await tapKey(tester, 'boltsPlace1Plus');
    await tapKey(tester, 'boltsResetDefaults');
    final now = state(tester).read(boltsSettingsProvider);
    expect(now.shownBuildCost, 3);
    expect(now.buildCost, isNull);
    expect(now.saveBonus, 2);
    expect(now.placeBolts, [5, 3, 2, 1, 1, 1, 1, 1]);
    expect(shown('boltsBuildCostValue'), '3');
  });
}
