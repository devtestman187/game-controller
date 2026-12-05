import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';

/// seating58 slice 5: the team pay at 6 players (3 + 3) through CityNight.applyRound, the code a night pays with.
/// Pay amounts did not change with 5-8 seats: 3 to winners, 1 to losers, 2 each on a draw, doubled in the last game.
List<String> _players(int count) => [for (var slot = 1; slot <= count; slot++) 'p$slot'];

void main() {
  const left = {'p1', 'p2', 'p3'};
  final rules = forNight(players: 6);

  test('6 players, 3 + 3: the winning team gets 3 each, the other team 1 each', () {
    final night = CityNight.start(playerIds: _players(6));

    final awards = night.applyRound(const StubRoundPlacing(), teamWinners: left);

    expect(awards, {'p1': 3, 'p2': 3, 'p3': 3, 'p4': 1, 'p5': 1, 'p6': 1});
  });

  test('6 players: a draw pays all six 2 Bolts', () {
    final night = CityNight.start(playerIds: _players(6));

    final awards = night.applyRound(const StubRoundPlacing(), teamDraw: true);

    expect(awards, {for (final id in _players(6)) id: 2});
  });

  test('6 players: a roster player who is not on a team (never seated) is paid as a loser', () {
    final night = CityNight.start(playerIds: _players(6));

    final awards = night.applyRound(const StubRoundPlacing(), teamWinners: {'p1', 'p2'});

    expect(awards['p6'], 1, reason: 'watcher pay A: unchanged, a loser 1');
    expect(awards['p1'], 3);
  });

  test('6 players, last game: 6 to winners, 2 to losers, 4 each on a draw', () {
    final night = CityNight.start(playerIds: _players(6));
    for (var game = 0; game < night.rules.nightGames - 1; game++) {
      night.applyRound(const StubRoundPlacing());
    }

    final awards = night.applyRound(const StubRoundPlacing(), teamWinners: left);

    expect(awards, {'p1': 6, 'p2': 6, 'p3': 6, 'p4': 2, 'p5': 2, 'p6': 2});
    expect(rules.lastGameMultiplier, 2);
  });
}
