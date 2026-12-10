import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/bolts_setting.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/ui/bolts_section.dart';

import '../support/night_harness.dart';
import 'city_rig.dart';
import 'systest_support.dart';

/// S-bolts-tunable: the host's Bolts settings steer the night that starts after them.

/// The settings screen's Bolts section, drawn over the rig's providers.
class _SectionApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(toyLookProvider);
    return ToyLookScope(
      look: look,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: toyTheme(look),
        home: const Scaffold(body: SingleChildScrollView(child: BoltsSection())),
      ),
    );
  }
}

Future<CityRig> _openBeforeNight(WidgetTester tester) async {
  final rig = await CityRig.open(tester, isNewNight: false);
  tester.view.physicalSize = const Size(960, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: rig.container,
      child: ToyStillSky(child: _SectionApp()),
    ),
  );
  await tester.pump();
  return rig;
}

String _shown(String key) => (find.byKey(Key(key)).evaluate().single.widget as Text).data!;

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pump();
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
}

/// Starts the night as the party night does, and records the zero Bolts every seat starts with.
void _startNight(CityRig rig) {
  rig.container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  rig.pay({for (final id in rig.seats) id: 0});
}

/// The Build card [id] is offered at the open stop.
ChoiceCardView _build(CityRig rig, String id) {
  final card = rig.container
      .read(cityStopProvider)!
      .controller
      .round!
      .cardsFor(id)
      .firstWhere((c) => c.id == stopBuildId);
  return ChoiceCardView(cost: card.cost, maxCount: card.maxCount, enabled: card.enabled);
}

/// The few fields of a Build card the case checks.
final class ChoiceCardView {
  ChoiceCardView({required this.cost, required this.maxCount, required this.enabled});

  final int? cost;
  final int maxCount;
  final bool enabled;

  @override
  String toString() => 'cost $cost, up to $maxCount, enabled $enabled';
}

void main() {
  systestWidgets('build cost 2 and +1 per place set in the settings steer the next night: card, cap and pay', (
    tester,
  ) async {
    final rig = await _openBeforeNight(tester);
    final [l, a, b] = rig.seats;
    expect(_shown('boltsBuildCostValue'), '3', reason: 'the section opens on the standard cost');

    await _tap(tester, 'boltsBuildCostMinus');
    for (var place = 1; place <= 8; place++) {
      await _tap(tester, 'boltsPlace${place}Plus');
    }
    expect(_shown('boltsBuildCostValue'), '2');
    expect([for (var p = 1; p <= 8; p++) _shown('boltsPlace${p}Value')], ['6', '4', '3', '2', '2', '2', '2', '2']);
    final saved = rig.container.read(boltsSettingsProvider);
    expect(saved.shownBuildCost, 2);
    expect(saved.placeBolts, [6, 4, 3, 2, 2, 2, 2, 2]);

    _startNight(rig);
    expect(rig.night.rules.tileCost, 2, reason: 'the night prices a tile at the configured cost');
    await rig.play(rig.solo({l: 3, a: 2, b: 1}));
    // The winners earn the configured Bolts: 6, 4 and 3, not the standard 5, 3 and 2.
    expect([for (final id in rig.seats) rig.night.bolts(id)], [6, 4, 3]);
    rig.pay({l: 6, a: 4, b: 3});

    // The Build card shows cost 2 and the cap that cost allows: 6 Bolts buy 3, 4 buy 2, 3 buy 1.
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty));
    final cards = [for (final id in rig.seats) _build(rig, id)];
    expect([for (final c in cards) c.cost], [2, 2, 2]);
    expect([for (final c in cards) c.maxCount], [3, 2, 1]);
    expect([for (final c in cards) c.enabled], [true, true, true]);
    for (final phone in rig.t.phones) {
      final card = phone.offers.last.cards.firstWhere((c) => c.id == stopBuildId);
      expect(card.cost, 2, reason: '${phone.id} is offered the configured cost on the wire');
    }

    // Everyone builds one tile for 2 Bolts.
    final reveals = await rig.finishStop(1);
    expect([for (final r in reveals) r.builds], [1, 1, 1]);
    expect([for (final id in rig.seats) rig.night.bolts(id)], [4, 2, 1]);
    for (final id in rig.seats) {
      expect(rig.night.bolts(id), rig.expected[id], reason: 'the hand count of $id');
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('after Reset to defaults a new night plays by the standard cost and pay', (tester) async {
    final rig = await _openBeforeNight(tester);
    final [l, a, b] = rig.seats;
    await _tap(tester, 'boltsBuildCostMinus');
    await _tap(tester, 'boltsPlace1Plus');
    await _tap(tester, 'boltsSaveBonusPlus');
    expect(_shown('boltsBuildCostValue'), '2');
    await _tap(tester, 'boltsResetDefaults');
    expect(_shown('boltsBuildCostValue'), '3');
    expect(_shown('boltsPlace1Value'), '5');
    expect(_shown('boltsSaveBonusValue'), '2');
    expect(rig.container.read(boltsSettingsProvider).buildCost, isNull, reason: 'a reset forgets the saved cost');

    _startNight(rig);
    expect(rig.night.rules.tileCost, 3);
    await rig.play(rig.solo({l: 3, a: 2, b: 1}));
    // The standard places pay 5, 3 and 2.
    expect([for (final id in rig.seats) rig.night.bolts(id)], [5, 3, 2]);
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty));
    final cards = [for (final id in rig.seats) _build(rig, id)];
    expect([for (final c in cards) c.cost], [3, 3, 3]);
    // 5 Bolts buy 1 tile at 3; 3 buy 1; 2 cannot pay (greyed, up to 1 on the wire).
    expect([for (final c in cards) c.maxCount], [1, 1, 1]);
    expect([for (final c in cards) c.enabled], [true, true, false]);
    final reveals = await rig.finishStop(1);
    expect([for (final r in reveals) r.builds], [1, 1, 0]);
    expect([for (final id in rig.seats) rig.night.bolts(id)], [2, 0, 4]);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
