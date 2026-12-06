import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show NightLength, partyNightProvider;
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart';

import '../support/all_looks.dart';
import '../support/night_harness.dart';
import 'city_rig.dart';
import 'late_join_support.dart' show placed;
import 'ob_phone.dart';
import 'ob_start_card.dart';

/// A City Rush night on a TV host for the opening1b stop cases: raw phones of the new build (`new-N`) and of the old
/// build (`old-N`), and optionally a local player, through the City rig's own stop, pay and save.
final class ObStop {
  ObStop._(this.rig, this.phones);

  /// The City rig whose night and stop the cases run.
  final CityRig rig;

  /// The raw phones, by id.
  final Map<String, ObPhone> phones;

  /// Opens the night with [newPhones] phones of the new build, [oldPhones] of the old build and, with [localPlayer], the
  /// host's own player; the night is started and nobody has played yet.
  static Future<ObStop> open(
    WidgetTester tester, {
    int newPhones = 2,
    int oldPhones = 0,
    bool localPlayer = false,
  }) async {
    final rig = await CityRig.open(
      tester,
      remotePhones: 0,
      localPlayer: localPlayer,
      look: HostLook.tv,
      isNewNight: false,
    );
    final phones = <String, ObPhone>{};
    for (var i = 1; i <= newPhones; i++) {
      phones['new-$i'] = await ObPhone.join(rig.t, 'new-$i', capabilities: newPhoneCapabilities);
    }
    for (var i = 1; i <= oldPhones; i++) {
      phones['old-$i'] = await ObPhone.join(rig.t, 'old-$i');
    }
    rig.phoneIds.addAll(phones.keys);
    rig.container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    return ObStop._(rig, phones);
  }

  /// The phones of the new build.
  List<ObPhone> get newOnes => [for (final e in phones.entries.where((e) => e.key.startsWith('new'))) e.value];

  /// Plays a game in which the seats place in [order] (the seats in their order by default) and the stop opens.
  Future<void> play([List<String>? order]) => rig.play(rig.solo(placed(order ?? rig.seats)));

  /// Seat [id] picks [cardId] of stop round [round] and locks it: a raw phone by its own vote, once it was offered
  /// the card, the others as the rig does.
  Future<void> pick(String id, int round, String cardId) async {
    final phone = phones[id];
    if (phone == null) return rig.pickCard(id, round, cardId);
    await rig.t.until(() {
      final offer = phone.last<ChoicesMessage>();
      return offer != null && offer.round == round && offer.cards.any((c) => c.id == cardId);
    });
    phone.pick(round, cardId);
  }

  /// Every seat saves, the stop closes and its reveal plays out.
  Future<void> finish(int round) async {
    final stopRound = rig.container.read(cityStopProvider)!.controller.round!;
    for (final id in rig.seats) {
      await pick(id, round, stopSaveId);
    }
    await rig.t.until(() => stopRound.lockedIds.length == rig.seats.length);
    stopRound.close();
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    rig.scheduler.fires.last();
    await rig.t.until(() => rig.container.read(cityStopProvider) == null);
  }
}
