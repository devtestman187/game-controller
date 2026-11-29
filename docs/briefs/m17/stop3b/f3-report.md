# stop3b f3 report: a co-op puzzle round pays as a team win or loss

## Summary

What changed:
- `packages/puzzle_game/lib/src/match.dart` `_roundResult`: `isTeam` is now `format != MatchFormat.solo`, so a one-board
  team format (2 or more players on one board) is a team round. Its winners are all its players when the board is
  finished (`coOpWon`), and none at time-up. Split formats keep their rule; solo keeps no winners. `draw` is still
  `format.split && winner == null`, so a co-op round is never a draw. Lines stay `RoundOutcome.done`.
- `packages/puzzle_game/test/match_round_test.dart`: the old "a solo match and a one-board team match are not team
  rounds" test is now "a solo match is not a team round" (the one-board team case moved out, as the brief changes it).
  Added two tests: a co-op board solved (isTeam true, winners `{p1, p2}`, draw false) and a co-op board timed out
  (isTeam true, winners empty, draw false).
- `packages/party_host/test/city/city_night_provider_test.dart`: four new tests in the existing team group, 3 players on
  one board, 5-game City Rush night.

Test counts seen (mine.sh, after the lib change): party_host OK 115 tests; puzzle_game OK 11 tests.
Before the lib change, the two new match tests failed (`Expected: true, Actual: <false>` on `isTeam`); the city tests
passed on the old code (see Decisions).

Computed expectations (3 players, one team round each):
- solved, one game: each player 3 Bolts, `[3, 3, 3]`.
- timed out, one game: each player 1 Bolt, `[1, 1, 1]`.
- last game, after 4 time-ups (`[4, 4, 4]`): a solved last game gives `[10, 10, 10]` (+6 each).
- last game time-up after 4 time-ups (`[4, 4, 4]`): `[6, 6, 6]` (+2 each).

Decisions:
- The co-op test is "all winners when solved" as the brief says; the `winner` field on `MatchResult` stays null for one
  board (it was already null for one board), so `outcomeFor` is unchanged. That is a choice, not a change.
- The city tests are in the one file the brief allows (`city_night_provider_test.dart`), even though the worker
  extract asks for new tests in a new file. The brief is the source of truth here.
- City provider code was not changed (brief: no `city_night.dart` change). It already pays `teamWinnerBolts` to the
  winners, `teamLoserBolts` to the rest, and doubles in the last game. So the four city tests pass on the old code too;
  they pin the behaviour now reached through the match, and they do not fail-first on their own.

Blocked: nothing.

## Self-check (docs/review-rules.md part A)

1. Host setups: the change is in the match result, not the host UI. A co-op board on a TV host and a phone host both go
   through `_roundResult`. Test: `a co-op round on one board, solved ...` (match_round_test.dart) covers the match
   result for both. Not verified on a device (no device run in this job).
2. Kept state: no new state was added. The round result is built at `_present.end()` as before. Test: the solved and
   time-up co-op tests read `m.result!.round` after the match ends.
3. Combination with pause, host away, player away, Get ready, dropped link, results, leave: not changed in this job; a
   co-op round reaches the night through the same `recordRound` path as before. Not separately tested.
4. Stayed inside `allow:`: yes; the formatter reported 6 files formatted in mine.sh, and `git status` shows only my
   three allowed files changed by me (other modified files were modified before the job started).
5. Nothing stopped.
6. Looks: no UI change in this job; the results card reads `isTeam` and `winners` and will now show a co-op board as a
   team round. Not checked visually.

## Hand-over

Questions for the owner:
1. Does any results card or view read `isTeam` to pick a layout? A one-board team round is now `isTeam` true, so a
   results screen that assumed a one-board round is not a team round would show it differently. Not checked in this job.
2. The four city tests pass before the change. If the owner wants the co-op pay rule pinned to fail-first, it would
   need a test at the match level that fails (the match tests already do this).

Suggestions:
- The `MatchResult.winner` doc says "a draw, or a one-board game" is null; a co-op win is now in `round.winners` but
  `winner` is still null. A later job may want `winner` to say so explicitly, but this job does not change it.

## Commit message — a draft

Team round on one board: a co-op win or loss

A puzzle round with everyone on one board (format team) is now a team round. Its winners are all the players when the
board is solved, and nobody wins at time-up, so the night pays 3 Bolts each for a win and 1 each for a loss, doubled in
the last game. Split formats and solo rounds keep their rules; a co-op round is never a draw. Tests for the match result
and the City Rush pay are added.

## Status row

stop3b f3: co-op one-board puzzle round pays as a team win/loss (match result + tests) — done; open: results-card check
of the one-board team layout on device.

## Delete

- none
