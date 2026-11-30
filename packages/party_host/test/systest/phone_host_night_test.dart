import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/gate_round.dart' show gateCardPrefix;
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart' show ChoicePickMessage, ChoicesMessage;

import '../support/all_looks.dart';
import 'city_rig.dart';
import 'systest_support.dart';

/// The rounds of a City Rush night, its team round and its gate game (CityRules.gateGame).
const _nightRounds = 5;
const _gateRound = 3;
const _teamRound = 2;

/// How long a phone's pick may take to reach the host, on the clock. The socket is only served in short real-time
/// slices, and late in a night a pick took over 5 s of clock to arrive (the rig waits 10 s in all), so the wire gets
/// a wider window here than the rig's default.
const _wireLimit = Duration(seconds: 60);

/// Sends the picks of every remote phone over the wire and waits until the host holds them locked, so the rig's own
/// [CityRig.finishStop] finds them in. The picks follow the rig's default: Build when a seat can pay and has a tile.
Future<Map<String, String>> _lockPhones(CityRig rig, int round, {Map<String, String> picks = const {}}) async {
  final cost = rig.night.rules.tileCost;
  final stopRound = rig.container.read(cityStopProvider)!.controller.round!;
  final chosen = <String, String>{};
  for (final id in rig.seats) {
    final isBuild = rig.night.bolts(id) >= cost && rig.night.tilesLeft(id) > 0;
    chosen[id] = picks[id] ?? (isBuild ? stopBuildId : stopSaveId);
  }
  for (final id in rig.phoneIds) {
    final phone = rig.t.phones.firstWhere((p) => p.id == id);
    await rig.t.until(() => phone.offers.isNotEmpty && phone.offers.last.round == round, limit: _wireLimit);
    phone.vote(phone.offers.last.cards.indexWhere((c) => c.id == chosen[id]));
    await rig.t.until(() => stopRound.lockedIds.contains(id), limit: _wireLimit);
  }
  return chosen;
}

/// The remote gate winner [winner] picks [rival] by wire, as [CityRig.gatePick] does, with the wider [_wireLimit].
Future<void> _gatePickByWire(CityRig rig, String winner, String rival) async {
  final controller = rig.container.read(cityStopProvider)!.controller;
  final pick = controller.round!;
  expect(pick.players, [winner], reason: 'only the gate winner is asked');
  final phone = rig.t.phones.firstWhere((p) => p.id == winner);
  bool isGateOffer(ChoicesMessage o) => o.cards.any((c) => c.id.startsWith(gateCardPrefix));
  await rig.t.until(() => phone.offers.any(isGateOffer), limit: _wireLimit);
  final offer = phone.offers.lastWhere(isGateOffer);
  phone.client.sendChoicePick(ChoicePickMessage(round: offer.round, pick: '$gateCardPrefix$rival', locked: true));
  await rig.t.until(() => pick.lockedIds.contains(winner), limit: _wireLimit);
  pick.close();
  await rig.t.until(() => controller.round != pick, limit: _wireLimit);
}

/// Why the night is skipped: see docs/briefs/m17/cityS1/s1phone-report.md. systestWidgets takes no skip, so the group does.
const _bugSkip = 'BUG: a remote phone pick takes 0.4 s over the WebSocket in game 1 and over 50 s by game 4';

void main() {
  group('phone host night', skip: _bugSkip, () {
    for (final look in HostLook.values) {
      _nightTest(look);
    }
  });
}

void _nightTest(HostLook look) {
  systestWidgets('a phone host plays a whole City Rush night with two remote phones by wire, $look', (tester) async {
    final rig = await CityRig.open(tester, look: look, mount: true);
    final [l, a, b] = rig.seats;
    final night = rig.night;
    expect(rig.t.phones.map((p) => p.id), [a, b], reason: 'the two remote phones sit on the WebSocket');
    expect(night.rules.gateGame, _gateRound);

    // Round 1: L 1st, A 2nd, B 3rd; A saves by wire, the others by the rig's default.
    await rig.play(rig.solo({l: 3, a: 2, b: 1}));
    rig.pay({l: rig.placeBolts(1, 1), a: rig.placeBolts(2, 1), b: rig.placeBolts(3, 1)});
    expect(night.gamesPlayed, 1);
    for (final id in rig.seats) {
      expect(night.bolts(id), rig.expected[id], reason: 'round 1 pay of $id');
    }
    var picks = await _lockPhones(rig, 1, picks: {a: stopSaveId});
    final first = await rig.finishStop(1, picks: picks);
    expect(first.firstWhere((r) => r.playerId == a).saved, isTrue, reason: 'a Save by wire is applied');

    // Round 2: a team round, A and B beat L.
    await rig.play(RoundResult(game: 'puzzle', winners: {a, b}, isTeam: true));
    rig.pay({l: teamLoserBolts, a: teamWinnerBolts, b: teamWinnerBolts});
    expect(night.gamesPlayed, _teamRound);
    picks = await _lockPhones(rig, _teamRound);
    final second = await rig.finishStop(_teamRound, picks: picks);
    final remoteBuilds = second.where((r) => r.playerId != l).fold<int>(0, (sum, r) => sum + r.builds);
    expect(remoteBuilds, greaterThan(0), reason: 'a remote phone built by wire');

    // Round 3, the gate game: the remote phone A wins and gates B by wire.
    await rig.play(rig.solo({a: 3, l: 2, b: 1}));
    rig.pay({a: rig.placeBolts(1, 3), l: rig.placeBolts(2, 3), b: rig.placeBolts(3, 3)});
    expect(night.board.gate, isNull);
    await _gatePickByWire(rig, a, b);
    final gate = night.board.gate!;
    expect(gate.roadId, night.tokenOf(b)!.roadId, reason: 'the gate stands on the rival\'s road');
    picks = await _lockPhones(rig, _gateRound);
    await rig.finishStop(_gateRound, picks: picks);
    expect(night.board.gate!.tileIndex, gate.tileIndex, reason: 'the gate was placed once and stays');

    // Rounds 4 and 5 (the last pays double).
    await rig.play(rig.solo({b: 3, a: 2, l: 1}));
    rig.pay({b: rig.placeBolts(1, 4), a: rig.placeBolts(2, 4), l: rig.placeBolts(3, 4)});
    picks = await _lockPhones(rig, 4);
    await rig.finishStop(4, picks: picks);
    await rig.play(rig.solo({b: 3, l: 2, a: 1}));
    rig.pay({b: rig.placeBolts(1, _nightRounds), l: rig.placeBolts(2, _nightRounds), a: rig.placeBolts(3, 5)});
    for (final id in rig.seats) {
      expect(find.byKey(Key('nightCrown-$id')), findsNothing, reason: 'no crown before the last stop is committed');
    }
    picks = await _lockPhones(rig, _nightRounds);
    await rig.finishStop(_nightRounds, picks: picks);
    await tester.pump();

    expect(night.gamesPlayed, _nightRounds);
    for (final id in rig.seats) {
      expect(night.bolts(id), rig.expected[id], reason: 'the Bolts of $id after the night, by hand');
    }
    expect(rig.container.read(partyNightProvider)!.isOver, isTrue);
    expect(night.champions(), isNotEmpty, reason: 'the champion is decided');
    for (final id in rig.seats) {
      expect(
        find.byKey(Key('nightCrown-$id')),
        night.champions().contains(id) ? findsOneWidget : findsNothing,
        reason: 'the crown of $id follows the City Rush champions ${night.champions()}',
      );
    }
    expect(night.board.gate!.tileIndex, gate.tileIndex, reason: 'no second gate');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
