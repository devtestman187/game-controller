// Checks for the study's per-cell statistics (v5_stats.dart): the definitions on known nights, the ranges of a run
// cell and the CSV row. A plain Dart script: run with `dart run tools/sim/v5_stats_test.dart`. Prints PASS or FAIL per
// check and sets the exit code to 1 when any check fails.
import 'dart:io';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'night_sim.dart';
import 'sim_cell.dart';
import 'strategies.dart';
import 'v5_stats.dart';
import 'variants.dart';

/// Nights in each run cell.
const cellNights = 60;

/// Players in the run cell with team rounds and the seat mix.
const cellPlayers = 5;

/// Team round chance of the run cell with team rounds.
const cellTeamChance = 0.5;

/// Players in each known night.
const knownPlayers = 3;

/// Seed of every run cell.
const cellSeed = 1;

/// The tiles, Bolts, Plaza arrivals, broke stops, V0 champions and V3 champions of one hand-built night.
typedef KnownNight = ({
  List<int> tiles,
  List<int> bolts,
  List<int?> arrivalStop,
  List<int> brokeStops,
  Set<String> champions,
  Set<String> championsV3,
});

/// The four hand-built nights the known-night checks count. Their expected values are worked out in the report.
final knownNights = <KnownNight>[
  (
    tiles: [10, 10, 4],
    bolts: [3, 7, 0],
    arrivalStop: [5, 5, null],
    brokeStops: [0, 1, 2],
    champions: {'p1'},
    championsV3: {'p1'},
  ),
  (
    tiles: [10, 4, 10],
    bolts: [4, 0, 4],
    arrivalStop: [5, null, 5],
    brokeStops: [0, 0, 1],
    champions: {'p0', 'p2'},
    championsV3: {'p0'},
  ),
  (
    tiles: [10, 3, 2],
    bolts: [1, 0, 0],
    arrivalStop: [5, null, null],
    brokeStops: [0, 0, 0],
    champions: {'p0'},
    championsV3: {'p0'},
  ),
  (
    tiles: [6, 6, 1],
    bolts: [2, 5, 0],
    arrivalStop: [null, null, null],
    brokeStops: [5, 5, 5],
    champions: {'p1'},
    championsV3: {'p1'},
  ),
];

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

/// The night [night] as a NightResult. A champion has a complete road when that champion has a Plaza arrival; tiles
/// after each game rise to the final tiles.
NightResult knownNight(KnownNight night) {
  final games = CityRules.standard.nightGames;
  return NightResult(
    games: games,
    tiles: night.tiles,
    bolts: night.bolts,
    tilesAfterGame: [
      for (var game = 0; game < games; game++)
        [for (final count in night.tiles) count * (game + 1) ~/ games],
    ],
    finalPlaces: const [],
    champions: night.champions,
    midLeaders: night.champions,
    midLast: 'p0',
    firstPlazaGame: null,
    gatedPlayer: null,
    gatesReceived: List.filled(night.tiles.length, 0),
    roadworksUsers: const {},
    roadworksCrews: 0,
    leaderReachedPlaza: night.champions.any(
      (id) => night.arrivalStop[int.parse(id.substring(1))] != null,
    ),
    arrivalStop: night.arrivalStop,
    championsV3: night.championsV3,
    brokeStops: night.brokeStops,
  );
}

/// The field of [row] under [column] of [v5CsvHeader].
String field(String row, String column) =>
    row.split(',')[v5CsvHeader.split(',').indexOf(column)];

void main() {
  final cell = V5Cell(
    variant: StudyVariant.v0,
    players: cellPlayers,
    population: adultPopulation,
    mix: 'seat3',
    nights: cellNights,
    seed: cellSeed,
    teamChance: cellTeamChance,
  );

  // (a) The same cell twice gives the same row, and the row has as many fields as the header.
  final firstRow = v5CsvRow(runV5Cell(cell));
  final secondRow = v5CsvRow(runV5Cell(cell));
  check(
    'runV5Cell: the same cell twice gives the same CSV row',
    firstRow == secondRow,
  );
  check(
    'v5CsvRow: as many fields as v5CsvHeader',
    firstRow.split(',').length == v5CsvHeader.split(',').length,
  );

  // (b) Every share is between 0 and 1; the players at the Plaza are between 0 and the players; the spread is >= 0.
  final run = runV5Cell(cell);
  final shares = [
    run.championPlaza,
    run.boltsDecide,
    run.v3Differs,
    run.sharedCrowns,
    run.brokeRate,
    ...?run.winShare?.values,
  ];
  check(
    'shares: every share is between 0 and 1',
    shares.every((share) => share >= 0 && share <= 1),
  );
  check(
    'playersAtPlaza: between 0 and the players in the night',
    run.playersAtPlaza >= 0 && run.playersAtPlaza <= cellPlayers,
  );
  check('spread: is not negative', run.spread >= 0);

  // (c) The definitions, on the known nights.
  final tally = V5Tally(strategiesFor('seat3', knownPlayers));
  for (final night in knownNights) {
    tally.addNight(knownNight(night));
  }
  final known = tally.stats(
    V5Cell(
      variant: StudyVariant.v0,
      players: knownPlayers,
      population: adultPopulation,
      mix: 'seat3',
      nights: knownNights.length,
      seed: cellSeed,
      teamChance: 0.0,
    ),
  );
  check(
    'boltsDecide: counts the two nights where two players tie on Plaza and tiles and one champion wins',
    known.boltsDecide == 0.5,
  );
  check(
    'sharedCrowns: counts the nights with two or more champions',
    known.sharedCrowns == 0.25,
  );
  check(
    'v3Differs: counts the nights where the V0 and V3 champions differ',
    known.v3Differs == 0.25,
  );
  check(
    'championPlaza: the share of nights where a champion has a complete road',
    known.championPlaza == 0.75,
  );
  check(
    'playersAtPlaza: the mean number of players with a Plaza arrival',
    known.playersAtPlaza == 1.25,
  );
  check(
    'spread: the mean of the most tiles minus the fewest',
    known.spread == 6.25,
  );

  // (d) One tilesPerStop value per game, not decreasing; the last one is the mean of the final tiles (76 / 4 = 19).
  final stops = known.tilesPerStop;
  var stopsRise = true;
  for (var stop = 1; stop < stops.length; stop++) {
    if (stops[stop] < stops[stop - 1]) stopsRise = false;
  }
  check(
    'tilesPerStop: one value per game, not decreasing',
    stops.length == CityRules.standard.nightGames && stopsRise,
  );
  check(
    'tilesPerStop: the last stop is the mean of the final tiles',
    stops.last == 19.0,
  );

  // The CSV header ends with one tiles_stop column per game of a night, numbered from 1.
  final headerColumns = v5CsvHeader.split(',');
  final stopColumns = [
    for (var stop = 1; stop <= CityRules.standard.nightGames; stop++)
      'tiles_stop$stop',
  ];
  check(
    'v5CsvHeader: ends in tiles_stop<N> for N = nightGames, one column per stop',
    headerColumns.last == 'tiles_stop${CityRules.standard.nightGames}' &&
        headerColumns
                .sublist(headerColumns.length - stopColumns.length)
                .join(',') ==
            stopColumns.join(','),
  );

  // (f) brokeRate is the total broke stops over nights x players x games: (3 + 1 + 0 + 15) / (4 x 3 x 5) = 19 / 60.
  check(
    'brokeRate: total broke stops over nights x players x games',
    (known.brokeRate - 19 / 60).abs() < 1e-9,
  );

  // (c, e) The strategy shares: a co-champion split 1/2, the seats of each strategy.
  final wins = known.winShare;
  check(
    'winShare: build 0.375, save 0.5, mixed 0.125 (1.5, 2, 0.5 over 4 nights)',
    wins?[Strategy.buildAtOnce] == 0.375 &&
        wins?[Strategy.saveFirst] == 0.5 &&
        wins?[Strategy.mixed] == 0.125,
  );
  check(
    'seats: one seat of each strategy in seat3 with three seats',
    known.seats?[Strategy.buildAtOnce] == 1 &&
        known.seats?[Strategy.saveFirst] == 1 &&
        known.seats?[Strategy.mixed] == 1,
  );

  // (e) A seat mix: the shares sum to 1 (0.001 rounding), an absent strategy is 0, and the seats count the seats.
  final seat2 = runV5Cell(
    V5Cell(
      variant: StudyVariant.v0,
      players: 4,
      population: adultPopulation,
      mix: 'seat2',
      nights: cellNights,
      seed: cellSeed,
      teamChance: 0.0,
    ),
  );
  final seat2Wins = seat2.winShare;
  check(
    'winShare: the three shares of a seat mix sum to 1 (0.001 rounding)',
    seat2Wins != null &&
        (seat2Wins.values.reduce((a, b) => a + b) - 1).abs() <= 0.001,
  );
  check('winShare: an absent strategy is 0', seat2Wins?[Strategy.mixed] == 0);
  check(
    'seats: four seats of seat2 are two build and two save',
    seat2.seats?[Strategy.buildAtOnce] == 2 &&
        seat2.seats?[Strategy.saveFirst] == 2 &&
        seat2.seats?[Strategy.mixed] == 0,
  );
  final seat2Row = v5CsvRow(seat2);
  check(
    'csv: the win columns of a seat mix are set',
    field(seat2Row, 'win_build') != '-',
  );
  final allBuildRow = v5CsvRow(
    runV5Cell(
      V5Cell(
        variant: StudyVariant.v0,
        players: 4,
        population: adultPopulation,
        mix: 'allBuild',
        nights: cellNights,
        seed: cellSeed,
        teamChance: 0.0,
      ),
    ),
  );
  check(
    'csv: a one-strategy mix has "-" in the strategy columns',
    field(allBuildRow, 'win_build') == '-' &&
        field(allBuildRow, 'seats_save') == '-',
  );

  // (f) The run cell's broke rate is a share.
  check(
    'brokeRate: is between 0 and 1 in a run cell',
    run.brokeRate >= 0 && run.brokeRate <= 1,
  );

  // (g) The row id.
  check(
    'v5RowId: <VARIANT>-p<players>-<population>-<mix>',
    v5RowId(
          V5Cell(
            variant: StudyVariant.v0,
            players: 5,
            population: adultPopulation,
            mix: 'allBuild',
            nights: cellNights,
            seed: cellSeed,
            teamChance: 0.0,
          ),
        ) ==
        'V0-p5-adult-allBuild',
  );
}
