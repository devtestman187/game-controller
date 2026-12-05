import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/gate_round.dart' show gateCardPrefix;
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';

import 'city_rig.dart';
import 'systest_support.dart';

/// The game of the night whose winner may gate a rival.
const _gateGame = 3;

void main() {
  // The gate pick and the build round of one stop carry the same round number. A phone that has the gate offer and
  // not yet the build offer looks, by round number alone, like a phone that has the stop's offer; a vote then indexes
  // the stale gate cards. The ordered events here hold the build offer back, as a slow delivery does, with no clock
  // or load.
  systestWidgets('a gate winner votes the stop only once the stop offer arrived, not on the gate offer of its round', (
    tester,
  ) async {
    final rig = await CityRig.open(tester, remotePhones: 3);
    final saves = {for (final id in rig.seats) id: stopSaveId};
    for (var game = 1; game < _gateGame; game++) {
      await rig.play(rig.solo({for (var i = 0; i < rig.seats.length; i++) rig.seats[i]: rig.seats.length - i}));
      await rig.finishStop(game, picks: saves);
    }
    final winner = rig.seats[1];
    final rival = rig.seats[2];
    await rig.play(rig.solo({winner: 3, rival: 2, rig.seats[0]: 1}));
    await rig.gatePick(winner, rival);

    final phone = rig.t.phones.firstWhere((p) => p.id == winner);
    await rig.t.until(() => phone.offers.last.cards.any((c) => c.id == stopSaveId));
    final stopOffer = phone.offers.removeLast();
    final gateCards = phone.offers.last.cards.where((c) => c.id.startsWith(gateCardPrefix));
    expect(gateCards, isNotEmpty, reason: 'the gate offer is last');
    expect(phone.offers.last.round, stopOffer.round, reason: 'the gate and the stop offer share the round number');

    Object? failure;
    StackTrace? trace;
    var finished = false;
    final vote = rig
        .pickCard(winner, _gateGame, stopSaveId)
        .then<void>(
          (_) => finished = true,
          onError: (Object error, StackTrace stack) {
            failure = error;
            trace = stack;
            finished = true;
          },
        );
    for (var turn = 0; turn < 5; turn++) {
      await Future<void>.microtask(() {});
    }
    if (failure != null) Error.throwWithStackTrace(failure!, trace!);
    expect(finished, isFalse, reason: 'the vote waits for the stop offer');

    phone.offers.add(stopOffer);
    await vote;
    expect(finished, isTrue);
    final stopRound = rig.container.read(cityStopProvider)!.controller.round!;
    await rig.t.until(() => stopRound.lockedIds.contains(winner));
    expect(stopRound.lockedIds, contains(winner), reason: 'the vote landed on the stop offer');
  });
}
