// Checks for the app's stop (StopModel.app, stop_app.dart). A plain Dart script: run with `dart run tools/sim/stop_app_test.dart`.
// Prints PASS or FAIL per check and sets the exit code to 1 when any check fails.
import 'dart:io';
import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'night_sim.dart';
import 'sim_rules.dart';
import 'stop_app.dart';
import 'stop_model.dart';

/// Nights per equivalence check: the default model must match StopModel.v3 on each of these seeds.
const seedCount = 50;

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

/// Saves at every stop it does not spend on Roadworks.
const saver = BotProfile(
  name: 'saver',
  skill: 0,
  noise: 1.4,
  saveChance: 1,
  roadworksChance: 0,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// Builds whenever it can and never saves.
const builder = BotProfile(
  name: 'builder',
  skill: 0,
  noise: 1.4,
  saveChance: 0,
  roadworksChance: 0,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// Sends a Roadworks crew whenever one is offered, and builds otherwise.
const roadworker = BotProfile(
  name: 'roadworker',
  skill: 0,
  noise: 1.4,
  saveChance: 0,
  roadworksChance: 1,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// Mixes the three choices and gates the leader now and then, so the equivalence check exercises every path.
const mixed = BotProfile(
  name: 'mixed',
  skill: 0,
  noise: 1.4,
  saveChance: 0.3,
  roadworksChance: 0.5,
  gatePolicy: GatePolicy.leader,
  noGateChance: 0.2,
);

/// Shipping City rules with a 3-Bolt tile (the standard road of 6 tiles, buildCap 3, saveBonus 2) and the Roadworks
/// variant [roadworks]; [kids] turns on the kids preset.
SimRules stopRules({
  RoadworksVariant roadworks = RoadworksVariant.r2,
  bool kids = false,
}) => SimRules(
  city: cityRulesWith(CityRules.standard, tileCost: 3, kidsPreset: kids),
  roadworks: roadworks,
);

/// Runs one app stop over [bolts] and [tiles] (player `i` is `p$i`); [order] is the seats, best first. [places] (default:
/// each seat's place by [order], 1 first) is each seat's place. Returns the crews that worked and the ids that sent one.
({int crews, Set<String> users}) runStop({
  required SimRules rules,
  required List<BotProfile> profiles,
  required List<int> order,
  required List<int> bolts,
  required List<int> tiles,
  List<bool>? gated,
  List<int>? places,
}) {
  final users = <String>{};
  final crews = stopApp(
    StopState(
      order: order,
      bolts: bolts,
      tiles: tiles,
      gated: gated ?? List.filled(profiles.length, false),
      ids: [for (var index = 0; index < profiles.length; index++) 'p$index'],
      places:
          places ??
          [
            for (var player = 0; player < profiles.length; player++)
              order.indexOf(player) + 1,
          ],
    ),
    rules: rules,
    profiles: profiles,
    random: Random(1),
    roadworksUsers: users,
  );
  return (crews: crews, users: users);
}

/// Whether two nights ended the same: the tiles and Bolts after every stop, the crews, the gates and the champions.
bool sameResult(NightResult a, NightResult b) =>
    a.tilesAfterGame.toString() == b.tilesAfterGame.toString() &&
    a.bolts.join(',') == b.bolts.join(',') &&
    a.roadworksCrews == b.roadworksCrews &&
    a.roadworksUsers.toString() == b.roadworksUsers.toString() &&
    a.gatedPlayer == b.gatedPlayer &&
    a.gatesReceived.join(',') == b.gatesReceived.join(',') &&
    a.champions.toString() == b.champions.toString();

void main() {
  final city = CityRules.standard;

  // Every player saves at the stop, not only the last place.
  final saveBolts = [4, 4, 4, 4];
  final saveTiles = [0, 0, 0, 0];
  runStop(
    rules: stopRules(),
    profiles: List.filled(4, saver),
    order: [0, 1, 2, 3],
    bolts: saveBolts,
    tiles: saveTiles,
  );
  check(
    'app: every player saves saveBonus at a stop, not only last place',
    saveBolts.join(',') ==
            '${4 + city.saveBonus},${4 + city.saveBonus},${4 + city.saveBonus},${4 + city.saveBonus}' &&
        saveTiles.join(',') == '0,0,0,0',
  );

  // A Build lays the tiles the Bolts pay for, up to buildCap and up to the tiles left (6 - 5 = 1 for p2).
  final buildBolts = [9, 100, 100];
  final buildTiles = [0, 0, 5];
  runStop(
    rules: stopRules(),
    profiles: List.filled(3, builder),
    order: [0, 1, 2],
    bolts: buildBolts,
    tiles: buildTiles,
  );
  check(
    'app: a Build pays per tile and stops at buildCap and at the tiles left',
    buildTiles.join(',') == '3,3,6' && buildBolts.join(',') == '0,91,97',
  );

  // Only the last place is offered Roadworks: one free tile, no Build that stop, and no other player uses it.
  final roadBolts = [9, 9, 9];
  final roadTiles = [0, 0, 0];
  final roadCrews = runStop(
    rules: stopRules(),
    profiles: List.filled(3, roadworker),
    order: [0, 1, 2],
    bolts: roadBolts,
    tiles: roadTiles,
  );
  check(
    'app: last place gets one free tile and does not also Build; other players never use Roadworks',
    roadTiles.join(',') == '3,3,1' &&
        roadBolts.join(',') == '0,0,9' &&
        roadCrews.crews == 1 &&
        roadCrews.users.join(',') == 'p2',
  );

  // A kids night never offers Roadworks, and never places a gate.
  final kidsBolts = [9, 9, 9];
  final kidsTiles = [0, 0, 0];
  final kidsCrews = runStop(
    rules: stopRules(kids: true),
    profiles: List.filled(3, roadworker),
    order: [0, 1, 2],
    bolts: kidsBolts,
    tiles: kidsTiles,
  );
  check(
    'kids night: no Roadworks at a stop, so the last place builds',
    kidsCrews.crews == 0 &&
        kidsCrews.users.isEmpty &&
        kidsTiles.join(',') == '3,3,3',
  );
  final kidsNight = simulateNight(
    NightConfig(
      rules: stopRules(kids: true),
      profiles: List.filled(4, roadworker),
      games: city.nightGames,
      stopModel: StopModel.app,
    ),
    1,
  );
  check(
    'kids night: a whole app night places no gate and lays no Roadworks crew',
    kidsNight.gatesReceived.every((count) => count == 0) &&
        kidsNight.roadworksCrews == 0,
  );

  // A gated next tile: the stop opens the gate for one tile of Bolts and lays no tile.
  final gateBolts = [3, 0];
  final gateTiles = [0, 0];
  final gateFlags = [true, false];
  runStop(
    rules: stopRules(),
    profiles: [builder, builder],
    order: [0, 1],
    bolts: gateBolts,
    tiles: gateTiles,
    gated: gateFlags,
  );
  check(
    'app: a gated next tile is opened for tileCost, with no tile laid',
    gateFlags.join(',') == 'false,false' &&
        gateBolts.join(',') == '0,2' &&
        gateTiles.join(',') == '0,0',
  );

  // A player who cannot afford a tile saves.
  final poorBolts = [2, 0];
  final poorTiles = [0, 0];
  runStop(
    rules: stopRules(),
    profiles: [builder, builder],
    order: [0, 1],
    bolts: poorBolts,
    tiles: poorTiles,
  );
  check(
    'app: a player who cannot afford a tile saves',
    poorBolts.join(',') == '${2 + city.saveBonus},${0 + city.saveBonus}' &&
        poorTiles.join(',') == '0,0',
  );

  // The default config is the v3 stop, and gives the same nights as an explicit v3 config.
  final profiles = [mixed, mixed, builder, saver];
  final rules = stopRules();
  final defaultConfig = NightConfig(
    rules: rules,
    profiles: profiles,
    games: city.nightGames,
  );
  final v3Config = NightConfig(
    rules: rules,
    profiles: profiles,
    games: city.nightGames,
    stopModel: StopModel.v3,
  );
  check(
    'default NightConfig plays StopModel.v3',
    defaultConfig.stopModel == StopModel.v3,
  );
  var identical = true;
  for (var seed = 1; seed <= seedCount; seed++) {
    if (!sameResult(
      simulateNight(defaultConfig, seed),
      simulateNight(v3Config, seed),
    ))
      identical = false;
  }
  check(
    'default NightConfig gives the same NightResult as StopModel.v3 for $seedCount seeds',
    identical,
  );
}
