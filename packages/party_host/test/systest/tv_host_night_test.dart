import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_scene.dart' show CitySnapshot;
import 'package:party_host/src/city/gate_round.dart' show gateCardPrefix, gateRivals;
import 'package:party_host/src/city/rules.dart' as rules;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart' show ChoicesMessage;

import '../support/all_looks.dart';
import 'city_rig.dart';

/// The game of the night that offers the gate.
const _gateRound = 3;

/// The games of a five-game night.
const _nightRounds = 5;

/// A solo round in which the seat [winnerIndex] places first and the others follow in seat order after it.
RoundResult _round(CityRig rig, int winnerIndex) {
  final n = rig.seats.length;
  return rig.solo({for (var k = 0; k < n; k++) rig.seats[(winnerIndex + k) % n]: n - k});
}

/// Bolts for [seat] after a round won by [winnerIndex], by the placement table.
int _bolts(CityRig rig, String seat, int winnerIndex, int game) {
  final n = rig.seats.length;
  final place = (rig.seats.indexOf(seat) - winnerIndex) % n + 1;
  return rules.placementBolts(place, isLastGame: game == _nightRounds, rules: rig.night.rules);
}

/// Plays a whole five-game night on a TV host with [phones] remote phones and no local player.
Future<void> _wholeNight(WidgetTester tester, int phones) async {
  final rig = await CityRig.open(tester, remotePhones: phones, localPlayer: false, look: HostLook.tv);
  final seats = rig.seats;
  expect(rig.localId, isNull);
  expect(seats, hasLength(phones));
  final night = rig.night;

  CityStopState? shown;
  rig.container.listen(cityStopProvider, (_, state) {
    if (state?.reveal != null) shown = state;
  });
  final ids = seats.toSet();

  for (var game = 1; game <= _nightRounds; game++) {
    final winner = (game - 1) % seats.length;
    await rig.play(_round(rig, winner));
    rig.pay({for (final id in seats) id: _bolts(rig, id, winner, game)});
    expect(night.gamesPlayed, game);
    for (final id in seats) {
      expect(night.bolts(id), rig.expected[id], reason: 'game $game pay of $id');
    }
    if (game == _gateRound) {
      final gateWinner = seats[winner];
      final rival = gateRivals(night, gateWinner).first;
      await rig.gatePick(gateWinner, rival);
      final offer = rig.t.phones
          .firstWhere((p) => p.id == gateWinner)
          .offers
          .lastWhere((o) => o.cards.any((c) => c.id.startsWith(gateCardPrefix)));
      final expectedRivals = phones - 1 < ChoicesMessage.maxCards ? phones - 1 : ChoicesMessage.maxCards;
      expect(offer.cards, hasLength(expectedRivals), reason: 'the gate offer lists at most 6 rivals');
      expect(offer.cards.any((c) => c.id == '$gateCardPrefix$gateWinner'), isFalse, reason: 'no self gate');
      expect(night.board.gate?.roadId, night.tokenOf(rival)?.roadId, reason: 'the gate stands on the rival road');
    }
    final reveals = await rig.finishStop(game);
    final state = shown;
    shown = null;
    expect(state, isNotNull, reason: 'game $game: the reveal was shown');
    expect({for (final r in reveals) r.playerId}, ids, reason: 'game $game: every seat is in the reveal');
    expect(reveals, hasLength(phones));
    for (final CitySnapshot snapshot in [?state?.before, ?state?.after]) {
      expect({for (final t in snapshot.tokens) t.playerId}, ids, reason: 'game $game: every seat has a token');
    }
    for (final id in seats) {
      expect(night.bolts(id), rig.expected[id], reason: 'game $game Bolts of $id after the stop');
    }
  }

  for (final phone in rig.t.phones) {
    expect(phone.offers, isNotEmpty, reason: '${phone.id} was offered cards');
    for (final offer in phone.offers) {
      expect(offer.cards.length, inInclusiveRange(1, ChoicesMessage.maxCards), reason: '${phone.id} offer size');
    }
  }
  expect(rig.container.read(partyNightProvider)!.isOver, isTrue);
  expect(night.champions(), isNotEmpty);
  expect(tester.takeException(), isNull);
}

void main() {
  for (final phones in [5, 8]) {
    // Skipped (owner 4A) for: BUG: remote phones' stop picks are intermittently lost on a TV host with 5+ phones; see
    // docs/briefs/m17/cityS1/s2tv-report.md. testWidgets takes only a bool for skip, and a skipped test opens no host,
    // so there is nothing for systestWidgets to close.
    testWidgets(
      'a TV host plays a whole night with $phones remote phones and no local player',
      (tester) => _wholeNight(tester, phones),
      skip: true,
    );
  }
}
