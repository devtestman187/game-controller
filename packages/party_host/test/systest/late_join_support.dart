import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart' show NightStage;
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';

import '../support/all_looks.dart';
import 'city_rig.dart';
import 'systest_support.dart';

/// Support for the latejoin system cases (LJ1-LJ13, docs/test/system-test-plan.md): a City Rush night on a TV host
/// with real WebSocket phones, and phones that connect after the night has started.

/// The id of the first phone that joins late; a second one is [lateId2].
const lateId = 'late-1';
const lateId2 = 'late-2';

/// A City Rush night on a TV host with [phones] remote phones (no local player), started and ready for game 1.
Future<CityRig> openLateNight(WidgetTester tester, {int phones = 3, bool mount = false}) =>
    CityRig.open(tester, remotePhones: phones, localPlayer: false, look: HostLook.tv, mount: mount);

/// The night's flow controller (built on the first read).
NightFlowController flowOf(CityRig rig) => rig.container.read(nightFlowControllerProvider)!;

/// Phone [id] connects and pairs now, and the host gets a second of the clock to act on it.
Future<SystestPhone> joinLate(CityRig rig, String id) async {
  final phone = await rig.t.addPhone(id);
  await rig.t.elapse(const Duration(seconds: 1));
  return phone;
}

/// Puts [id] among the rig's seats, so [CityRig.finishStop] has it pick, and starts its hand count at what it holds.
void seatInRig(CityRig rig, String id) {
  rig.phoneIds.add(id);
  rig.expected[id] = rig.night.bolts(id);
}

/// Expects the flow to stand at the how-to card of [round].
Future<void> expectHowTo(CityRig rig, int round) async {
  await rig.t.elapse(const Duration(milliseconds: 500));
  final flow = flowOf(rig).flow;
  expect(flow.stage, NightStage.howTo, reason: 'the night waits at a how-to card');
  expect(flow.round, round, reason: 'the card of game $round');
}

/// A solo round where the seats of [ids] place in the order given, the first winning.
Map<String, int> placed(List<String> ids) => {for (var i = 0; i < ids.length; i++) ids[i]: ids.length - i};

/// The first start road no player owns: the corners in order, then their lanes.
String firstFreeRoad(CityNight night) {
  final owned = {for (final id in night.playerIds) night.tokenOf(id)!.roadId};
  final rules = night.rules;
  return [
    ...rules.corners,
    for (final corner in rules.corners) '$corner${rules.laneSuffix}',
  ].firstWhere((road) => !owned.contains(road));
}

/// The smallest tile position among the night's players.
int slowestTile(CityNight night) =>
    night.playerIds.map((id) => night.tokenOf(id)!.tilePosition).reduce((a, b) => a < b ? a : b);

/// The fewest tiles any of the night's players has built.
int fewestBuilt(CityNight night) => night.playerIds.map(night.tilesBuilt).reduce((a, b) => a < b ? a : b);

/// Gives [id] exactly [target] Bolts by the night's own pay: Save bonuses up past it, then a spend down to it.
void setBolts(CityNight night, String id, int target) {
  while (night.bolts(id) < target) {
    night.saveBolts(id);
  }
  night.spend(id, night.bolts(id) - target);
}

/// A night at the how-to card of game 5, the last: games 1 to 4 are recorded on the night by hand, the flow is built
/// after them (it resumes at game 4's scoreboard), and game 4's stop is played out.
Future<CityRig> openAtLastCard(WidgetTester tester, {int phones = 3, bool mount = false}) async {
  final rig = await openLateNight(tester, phones: phones, mount: mount);
  for (var game = 1; game <= 4; game++) {
    rig.container.read(partyNightProvider.notifier).recordRound(rig.solo(placed(rig.seats)));
  }
  final flow = flowOf(rig);
  flow.next();
  await rig.t.until(() => rig.container.read(cityStopProvider) != null);
  await rig.finishStop(4);
  await expectHowTo(rig, 5);
  return rig;
}
