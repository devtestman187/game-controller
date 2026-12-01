import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/director_input.dart';
import 'package:party_host/src/night/night_captions.dart';
import 'package:party_host/src/night/night_director.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/text/night_text.dart';
import 'package:puzzle_game/puzzle_game.dart';

const _shapeEasy = Variant(game: VariantGame.shapeRace, tier: Level.easy);
const _shapeMedium = Variant(game: VariantGame.shapeRace, tier: Level.medium);
const _shapeHard = Variant(game: VariantGame.shapeRace, tier: Level.hard);
const _arenaEasy = Variant(game: VariantGame.arenaRace, tier: Level.easy, mapId: 'playroom');
const _arenaMedium = Variant(game: VariantGame.arenaRace, tier: Level.medium, mapId: 'playroom');
const _arenaMediumCastle = Variant(game: VariantGame.arenaRace, tier: Level.medium, mapId: 'block-castle');
const _arenaHard = Variant(game: VariantGame.arenaRace, tier: Level.hard, mapId: 'playroom');

/// The pick for [seed] over the whole easy..hard range, which must exist.
DirectorPick _pickOrFail(List<Variant> pool, List<Variant> played, List<int> totals, int seed) {
  final pick = const NightDirector().pick(
    DirectorInput(pool: pool, played: played, totals: totals, min: Level.easy, max: Level.hard),
    random: Random(seed),
  );
  if (pick == null) fail('no pick for seed $seed');
  return pick;
}

/// The variants the director picks over eight rounds at fixed [totals], with one Random(7) for the whole night.
List<Variant> _eightPicks(List<int> totals) {
  const pool = [_shapeEasy, _shapeMedium, _shapeHard, _arenaEasy, _arenaMedium, _arenaMediumCastle, _arenaHard];
  final random = Random(7);
  final played = <Variant>[];
  for (var round = 1; round <= 8; round++) {
    final pick = const NightDirector().pick(
      DirectorInput(pool: pool, played: played, totals: totals, min: Level.easy, max: Level.hard),
      random: random,
    );
    if (pick == null) fail('no pick in round $round');
    played.add(pick.variant);
  }
  return played;
}

void main() {
  test('the same tier as the last round reads as steady, the same level again', () {
    // Lead 4 of 10 is steady, and arenaMedium is the same tier as the last round's shapeMedium.
    final pick = _pickOrFail(const [_shapeMedium, _arenaMedium], const [_shapeMedium], const [10, 6], 1);
    expect(pick, const DirectorPick(_arenaMedium, DirectorReason.steady));
    expect(captionFor(NightHowTo(2, reason: pick.reason)), 'How to play round 2: the same level again');
    expect(
      NightText.nextGame('Shape Race', directorReasonPhrase(pick.reason)),
      'Next: Shape Race, the same level again',
    );
  });

  test('a solo table keeps the same tier as steady', () {
    final pick = _pickOrFail(const [_shapeMedium, _arenaMedium], const [_shapeMedium], const [10], 1);
    expect(pick, const DirectorPick(_arenaMedium, DirectorReason.steady));
  });

  test('a steady table that rises one tier reads as a different level this time', () {
    // Lead 4 of 10 is steady and the last round was medium. Only shapeHard is left, so the tier rises to hard.
    final pick = _pickOrFail(const [_shapeMedium, _shapeHard], const [_shapeMedium], const [10, 6], 1);
    expect(pick, const DirectorPick(_shapeHard, DirectorReason.levelChanged));
    expect(captionFor(NightHowTo(2, reason: pick.reason)), 'How to play round 2: a different level this time');
    expect(
      NightText.nextGame('Shape Race', directorReasonPhrase(pick.reason)),
      'Next: Shape Race, a different level this time',
    );
  });

  test('a steady table that falls one tier reads as a different level this time', () {
    // Lead 4 of 10 is steady and the last round was medium. Only shapeEasy is left, so the tier falls to easy.
    for (var seed = 1; seed <= 20; seed++) {
      final pick = _pickOrFail(const [_shapeMedium, _shapeEasy], const [_shapeMedium], const [10, 6], seed);
      expect(pick, const DirectorPick(_shapeEasy, DirectorReason.levelChanged), reason: 'seed $seed');
    }
  });

  test('a close table that cannot rise and falls reads as a different level this time', () {
    // Lead 1 of 10 is close, but the last round was hard, so nothing rises. shapeMedium is the nearest tier left.
    final pick = _pickOrFail(const [_shapeEasy, _shapeMedium], const [_shapeHard], const [10, 9], 1);
    expect(pick, const DirectorPick(_shapeMedium, DirectorReason.levelChanged));
  });

  test('a solo table that changes tier reads as a different level this time', () {
    // One total has no lead, so the table is steady: the last round was medium, and the tie between easy and hard goes
    // to the easier shapeEasy, which is a tier change.
    final pick = _pickOrFail(const [_shapeEasy, _shapeHard], const [_shapeMedium], const [10], 1);
    expect(pick, const DirectorPick(_shapeEasy, DirectorReason.levelChanged));
  });

  test('the how-to card of a level change keeps its reason name in its facts', () {
    expect(const NightHowTo(2, reason: DirectorReason.levelChanged).facts, {'round': 2, 'reason': 'levelChanged'});
  });

  test('every other reason keeps the reason name in its facts as before', () {
    const names = [
      (DirectorReason.opening, 'opening'),
      (DirectorReason.steady, 'steady'),
      (DirectorReason.easedAfterLopsided, 'easedAfterLopsided'),
      (DirectorReason.raisedAtCloseTable, 'raisedAtCloseTable'),
      (DirectorReason.kindForLastPlace, 'kindForLastPlace'),
    ];
    for (final (reason, name) in names) {
      expect(NightHowTo(2, reason: reason).facts, {'round': 2, 'reason': name}, reason: name);
    }
  });

  test('the first round is an easy start with reason opening', () {
    final pick = _pickOrFail(const [_shapeEasy, _shapeHard], const [], const [0, 0], 1);
    expect(pick, const DirectorPick(_shapeEasy, DirectorReason.opening));
    expect(captionFor(NightHowTo(1, reason: pick.reason)), 'How to play round 1: an easy start');
  });

  test('a lopsided table with a kind variant still picks it with reason kindForLastPlace', () {
    for (var seed = 1; seed <= 20; seed++) {
      final pick = _pickOrFail(const [_shapeEasy, _arenaMedium], const [_shapeHard], const [10, 2], seed);
      expect(pick, const DirectorPick(_shapeEasy, DirectorReason.kindForLastPlace), reason: 'seed $seed');
    }
  });

  test('a lopsided table with no kind variant still eases with reason easedAfterLopsided', () {
    for (var seed = 1; seed <= 20; seed++) {
      final pick = _pickOrFail(const [_shapeHard, _shapeMedium, _arenaMedium], const [_shapeHard], const [10, 2], seed);
      expect(pick.reason, DirectorReason.easedAfterLopsided, reason: 'seed $seed');
      expect(pick.variant.tier, Level.medium, reason: 'seed $seed');
    }
  });

  test('a close table that can rise still raises with reason raisedAtCloseTable', () {
    for (var seed = 1; seed <= 20; seed++) {
      final pick = _pickOrFail(const [_shapeEasy, _shapeMedium, _shapeHard], const [_shapeEasy], const [10, 9], seed);
      expect(pick, const DirectorPick(_shapeMedium, DirectorReason.raisedAtCloseTable), reason: 'seed $seed');
    }
  });

  test('a close night picks the same eight variants as before the level-change reason', () {
    expect(_eightPicks(const [10, 9]), const [
      _shapeEasy,
      _arenaMediumCastle,
      _shapeHard,
      _arenaHard,
      _shapeHard,
      _arenaHard,
      _shapeHard,
      _arenaHard,
    ]);
  });

  test('a lopsided night picks the same eight variants as before the level-change reason', () {
    expect(_eightPicks(const [10, 2]), const [
      _shapeEasy,
      _arenaEasy,
      _shapeEasy,
      _arenaEasy,
      _shapeEasy,
      _arenaEasy,
      _shapeEasy,
      _arenaEasy,
    ]);
  });
}
