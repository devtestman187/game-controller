/// The tune5 study's per-cell statistics: one cell (variant, players, population, seat mix, nights) played with the
/// app's stop, and the metrics the study reads from its nights. The nights come from [simulateNight]; nothing here
/// changes the model.
import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'night_sim.dart';
import 'sim_report.dart';
import 'stop_model.dart';
import 'strategies.dart';
import 'variants.dart';

/// One cell of the study: the variant, the players, the population, the seat mix, the nights, the first night's seed
/// and the chance that a game is a team round. Night k uses the seed [seed] + k.
final class V5Cell {
  /// Creates a cell. [population] is a population name of sim_cell.dart; [mix] one of strategyMixNames.
  const V5Cell({
    required this.variant,
    required this.players,
    required this.population,
    required this.mix,
    required this.nights,
    required this.seed,
    required this.teamChance,
  });

  /// The study variant the nights play.
  final StudyVariant variant;

  /// The number of players in each night.
  final int players;

  /// The population name: the bots of each seat.
  final String population;

  /// The seat mix: the stop strategy of each seat (strategyMixNames).
  final String mix;

  /// The number of nights in the cell.
  final int nights;

  /// The seed of the first night.
  final int seed;

  /// The chance that each game is a team round; 0 plays none.
  final double teamChance;
}

/// The metrics of one cell over its nights. A share is between 0 and 1. The strategy maps are null when the mix is not
/// a seat mix: a one-strategy mix has no strategy to compare.
final class V5Stats {
  /// Creates the stats of [cell]. Built by [V5Tally.stats]; the fields are described where they are declared.
  const V5Stats({
    required this.cell,
    required this.championPlaza,
    required this.playersAtPlaza,
    required this.spread,
    required this.boltsDecide,
    required this.v3Differs,
    required this.sharedCrowns,
    required this.winShare,
    required this.seats,
    required this.brokeRate,
    required this.tilesPerStop,
    required this.teamRoundsPerNight,
  });

  /// The cell these stats describe.
  final V5Cell cell;

  /// The share of nights where a champion has a complete road (reached the Plaza).
  final double championPlaza;

  /// The mean number of players with a complete road at the end of a night.
  final double playersAtPlaza;

  /// The mean over nights of (most tiles - fewest tiles) at the end.
  final double spread;

  /// The share of nights where Bolts alone decide the champion: one champion, tied with another player on Plaza
  /// reached and on tiles.
  final double boltsDecide;

  /// The share of nights where the V0 champions ([NightResult.champions]) differ from the V3 champions.
  final double v3Differs;

  /// The share of nights with two or more champions.
  final double sharedCrowns;

  /// Per strategy, the share of the champion crowns its seats won, a co-champion's crown split between them; null when
  /// the mix is not a seat mix.
  final Map<Strategy, double>? winShare;

  /// Per strategy, the number of seats that play it; null when the mix is not a seat mix.
  final Map<Strategy, int>? seats;

  /// The share of the player-stops where a player held fewer Bolts than one tile costs.
  final double brokeRate;

  /// The mean over nights of the tiles built by all players after each game: one value per game, in game order.
  final List<double> tilesPerStop;

  /// The mean number of team rounds per night.
  final double teamRoundsPerNight;
}

/// Adds up the nights of one cell; [stats] turns the sums into the metrics. [strategies] gives each seat its strategy,
/// in seat order.
final class V5Tally {
  /// Creates an empty tally of the seats' [strategies].
  V5Tally(this.strategies);

  /// The strategy of each seat, in seat order.
  final List<Strategy> strategies;

  /// The nights added so far.
  var nights = 0;

  var _plazaNights = 0;
  var _playersAtPlazaSum = 0;
  var _spreadSum = 0;
  var _boltsDecideNights = 0;
  var _v3DiffersNights = 0;
  var _sharedCrownNights = 0;
  var _brokeSum = 0;
  var _playerGames = 0;
  var _teamRoundSum = 0;
  final _tilesByStop = <int>[];
  final _winSums = <Strategy, double>{};

  /// Adds one night of the cell.
  void addNight(NightResult result) {
    nights += 1;
    final tiles = result.tiles;
    _spreadSum += tiles.reduce(max) - tiles.reduce(min);
    _playersAtPlazaSum += result.arrivalStop
        .where((stop) => stop != null)
        .length;
    if (result.leaderReachedPlaza) _plazaNights += 1;
    if (_boltsDecide(result)) _boltsDecideNights += 1;
    if (result.champions.difference(result.championsV3).isNotEmpty ||
        result.championsV3.difference(result.champions).isNotEmpty) {
      _v3DiffersNights += 1;
    }
    if (result.champions.length >= 2) _sharedCrownNights += 1;
    _brokeSum += result.brokeStops.fold(0, (sum, count) => sum + count);
    _playerGames += result.tiles.length * result.games;
    _teamRoundSum += result.teamRounds;
    for (var game = 0; game < result.tilesAfterGame.length; game++) {
      if (game == _tilesByStop.length) _tilesByStop.add(0);
      _tilesByStop[game] += result.tilesAfterGame[game].fold(
        0,
        (sum, count) => sum + count,
      );
    }
    // A night has one or more champions, so each one shares a full crown between them.
    final crownShare = 1 / result.champions.length;
    for (final id in result.champions) {
      final strategy = strategies[_seatOf(id)];
      _winSums[strategy] = (_winSums[strategy] ?? 0) + crownShare;
    }
  }

  /// The metrics of the added nights for [cell]. Needs at least one night; [runV5Cell] rejects a cell with none.
  V5Stats stats(V5Cell cell) {
    final seatMix = isSeatMix(cell.mix);
    return V5Stats(
      cell: cell,
      championPlaza: _plazaNights / nights,
      playersAtPlaza: _playersAtPlazaSum / nights,
      spread: _spreadSum / nights,
      boltsDecide: _boltsDecideNights / nights,
      v3Differs: _v3DiffersNights / nights,
      sharedCrowns: _sharedCrownNights / nights,
      winShare: seatMix
          ? {
              for (final strategy in Strategy.values)
                strategy: (_winSums[strategy] ?? 0) / nights,
            }
          : null,
      seats: seatMix
          ? {
              for (final strategy in Strategy.values)
                strategy: strategies.where((seat) => seat == strategy).length,
            }
          : null,
      brokeRate: _brokeSum / _playerGames,
      tilesPerStop: [for (final total in _tilesByStop) total / nights],
      teamRoundsPerNight: _teamRoundSum / nights,
    );
  }
}

/// The player ids of a night are 'p' + the seat (night_sim.dart); this is the seat of [playerId].
int _seatOf(String playerId) => int.parse(playerId.substring(1));

/// Whether Bolts alone decide the night: one champion, and at least one other player is tied with that champion on a
/// complete road at the end (Plaza reached) and on tiles; the Bolts then pick the champion (rankFinal).
bool _boltsDecide(NightResult result) {
  if (result.champions.length != 1) return false;
  final champion = _seatOf(result.champions.single);
  final reached = result.arrivalStop[champion] != null;
  var tied = 0;
  for (var seat = 0; seat < result.tiles.length; seat++) {
    final sameReach = (result.arrivalStop[seat] != null) == reached;
    if (sameReach && result.tiles[seat] == result.tiles[champion]) tied += 1;
  }
  return tied >= 2;
}

/// Plays every night of [cell] with the app's stop and returns its metrics. Night k uses the seed [V5Cell.seed] + k.
/// Throws an [ArgumentError] when the cell has no nights. [onNight], when given, sees each finished night (a read only).
V5Stats runV5Cell(V5Cell cell, {void Function(NightResult night)? onNight}) {
  if (cell.nights < 1)
    throw ArgumentError.value(cell.nights, 'nights', 'must be at least 1');
  final strategies = strategiesFor(cell.mix, cell.players);
  final config = NightConfig(
    rules: variantRules(
      cell.variant,
      players: cell.players,
      kids: cell.population == kidsPopulation,
    ),
    profiles: populationProfiles(cell.population, cell.players),
    games: CityRules.standard.nightGames,
    stopModel: StopModel.app,
    strategies: strategies,
    teamRoundChance: cell.teamChance,
  );
  final tally = V5Tally(strategies);
  for (var night = 0; night < cell.nights; night++) {
    final result = simulateNight(config, cell.seed + night);
    tally.addNight(result);
    onNight?.call(result);
  }
  return tally.stats(cell);
}

/// The variant's label in the study's ids and CSV: the upper-case name, as in 'V0'.
String _variantLabel(StudyVariant variant) => variant.name.toUpperCase();

/// The row id of [cell]: `<VARIANT>-p<players>-<population>-<mix>`, for example `V0-p5-adult-allBuild`.
String v5RowId(V5Cell cell) =>
    '${_variantLabel(cell.variant)}-p${cell.players}-${cell.population}-${cell.mix}';

/// The tiles columns of [v5CsvHeader]: one `tiles_stop<N>` per game of a night, N from 1 to the game count.
final List<String> v5StopColumns = [
  for (var stop = 1; stop <= CityRules.standard.nightGames; stop++)
    'tiles_stop$stop',
];

/// The CSV header: one column per field of [v5CsvRow], in the same order.
final v5CsvHeader = [
  'row_id,variant,players,population,mix,nights,seed,team_chance,'
      'champion_plaza_rate,players_at_plaza,tile_spread,bolts_decide_rate,v3_differs_rate,'
      'shared_crown_rate,broke_rate,team_rounds_per_night,'
      'win_build,win_save,win_mixed,seats_build,seats_save,seats_mixed',
  ...v5StopColumns,
].join(',');

/// The strategies in the order of the strategy columns of [v5CsvHeader] (build, save, mixed).
const _strategyColumns = [
  Strategy.buildAtOnce,
  Strategy.saveFirst,
  Strategy.mixed,
];

/// A number of the CSV: [csvDecimalPlaces] decimals; a null metric is '-'.
String _csvNumber(double? value) =>
    value == null ? '-' : value.toStringAsFixed(csvDecimalPlaces);

/// A seat count of the CSV; '-' when the mix is not a seat mix.
String _csvSeats(Map<Strategy, int>? seats, Strategy strategy) =>
    seats == null ? '-' : '${seats[strategy] ?? 0}';

/// One CSV line for [stats], with the columns of [v5CsvHeader]. Strategy columns are '-' for a one-strategy mix.
String v5CsvRow(V5Stats stats) {
  final cell = stats.cell;
  return [
    v5RowId(cell),
    _variantLabel(cell.variant),
    '${cell.players}',
    cell.population,
    cell.mix,
    '${cell.nights}',
    '${cell.seed}',
    _csvNumber(cell.teamChance),
    _csvNumber(stats.championPlaza),
    _csvNumber(stats.playersAtPlaza),
    _csvNumber(stats.spread),
    _csvNumber(stats.boltsDecide),
    _csvNumber(stats.v3Differs),
    _csvNumber(stats.sharedCrowns),
    _csvNumber(stats.brokeRate),
    _csvNumber(stats.teamRoundsPerNight),
    for (final strategy in _strategyColumns)
      _csvNumber(stats.winShare?[strategy]),
    for (final strategy in _strategyColumns) _csvSeats(stats.seats, strategy),
    for (final tiles in stats.tilesPerStop) _csvNumber(tiles),
  ].join(',');
}
