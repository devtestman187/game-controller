// Checks that the app's stop offers Roadworks to every seat on the lowest place (StopState.places), as the app does, not
// only to the last seat in order. A plain Dart script: run with `dart run tools/sim/roadworks_places_test.dart`.
// Prints PASS or FAIL per check and sets the exit code to 1 when any check fails.
import 'dart:io';
import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'sim_rules.dart';
import 'stop_app.dart';

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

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

/// Shipping City rules with the Roadworks variant r2 on; [kids] turns on the kids preset and [gateBlocks] sets
/// whether a gated next tile stops Roadworks.
SimRules placesRules({bool kids = false, bool gateBlocks = true}) => SimRules(
  city: cityRulesWith(CityRules.standard, tileCost: 3, kidsPreset: kids),
  roadworks: RoadworksVariant.r2,
  gateBlocksRoadworks: gateBlocks,
);

/// The ids in [users], sorted and joined with commas.
String usersOf(Set<String> users) => (users.toList()..sort()).join(',');

/// Runs one app stop for four seats (`p0`..`p3`), each a [roadworker] with 9 Bolts and no tiles. [order] is the seats,
/// best first; [places] is each seat's place; [gated] marks the seats whose next tile has a gate.
({int crews, Set<String> users}) stopWith({
  required SimRules rules,
  required List<int> order,
  required List<int> places,
  List<bool>? gated,
}) {
  final users = <String>{};
  final crews = stopApp(
    StopState(
      order: order,
      bolts: [9, 9, 9, 9],
      tiles: [0, 0, 0, 0],
      gated: gated ?? [false, false, false, false],
      ids: ['p0', 'p1', 'p2', 'p3'],
      places: places,
    ),
    rules: rules,
    profiles: List.filled(4, roadworker),
    random: Random(1),
    roadworksUsers: users,
  );
  return (crews: crews, users: users);
}

void main() {
  // (a) A team round: the winners (seats 0 and 2) place 1, the losers (seats 1 and 3) place 2. Both losers are offered
  // Roadworks, and the winners are not.
  final teamRound = stopWith(
    rules: placesRules(),
    order: [0, 2, 1, 3],
    places: [1, 2, 1, 2],
  );
  check(
    'team round: both losing seats send a Roadworks crew and the winning seats do not',
    teamRound.crews == 2 && usersOf(teamRound.users) == 'p1,p3',
  );

  // (b) A solo round places 1, 2, 3, 4: only the fourth place is offered Roadworks.
  final soloRound = stopWith(
    rules: placesRules(),
    order: [0, 1, 2, 3],
    places: [1, 2, 3, 4],
  );
  check(
    'solo round: only the fourth place sends a Roadworks crew',
    soloRound.crews == 1 && usersOf(soloRound.users) == 'p3',
  );

  // (c) Everyone places 1 (a draw): nobody is last, so nobody is offered Roadworks.
  final draw = stopWith(
    rules: placesRules(),
    order: [0, 1, 2, 3],
    places: [1, 1, 1, 1],
  );
  check(
    'draw: every seat places 1, so no seat sends a Roadworks crew',
    draw.crews == 0 && draw.users.isEmpty,
  );

  // (d) A kids night never offers Roadworks, even to the losing side of a team round.
  final kidsTeamRound = stopWith(
    rules: placesRules(kids: true),
    order: [0, 2, 1, 3],
    places: [1, 2, 1, 2],
  );
  check(
    'kids night: a team round sends no Roadworks crew',
    kidsTeamRound.crews == 0 && kidsTeamRound.users.isEmpty,
  );

  // (e) The losing seat 1 has a gate on its next tile, and the rules say a gate blocks Roadworks: seat 1 is not
  // offered, so only seat 3 sends a crew.
  final gatedLoser = stopWith(
    rules: placesRules(),
    order: [0, 2, 1, 3],
    places: [1, 2, 1, 2],
    gated: [false, true, false, false],
  );
  check(
    'gated loser: a gate on the next tile blocks Roadworks, so only the other losing seat sends a crew',
    gatedLoser.crews == 1 && usersOf(gatedLoser.users) == 'p3',
  );

  // Control for (e): with the gate not blocking Roadworks, the gated losing seat is offered it again.
  final gateIgnored = stopWith(
    rules: placesRules(gateBlocks: false),
    order: [0, 2, 1, 3],
    places: [1, 2, 1, 2],
    gated: [false, true, false, false],
  );
  check(
    'gated loser: with gateBlocksRoadworks off, the gated losing seat is offered Roadworks',
    gateIgnored.crews == 2 && usersOf(gateIgnored.users) == 'p1,p3',
  );
}
