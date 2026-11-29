# stop3b t1a report: RoundResult.isTeam

## Summary

- Added an explicit per-round team flag to `RoundResult`: `isTeam` (named ctor param, default `false`, final field, included in `==` and `hashCode`).
- The puzzle match now sets `isTeam: format.split` next to `draw:`, so split (1v1, 2v2) rounds are team rounds; solo and one-board `team` rounds are not.
- Bumper and arena were not touched; they keep the default (solo). No City night code, no wire or save change.
- Tests-first: exempt, the flag has no earlier behaviour. The new tests were written and run first and failed to compile on the old code (`isTeam` undefined), then passed after the change.
- Test counts seen in this job: `tools/mine.sh` reported `OK 9 tests packages/game_kit` and `OK 9 tests packages/puzzle_game`. The touched test files hold 8 `test(` blocks each (`round_result_test.dart` 8, `match_round_test.dart` 8); the 9 from mine.sh was not broken down further.
- Analyzer on the four changed files: `No issues found!`.

### Decisions

- Added the new tests to the two existing test files the brief names (`round_result_test.dart`, `match_round_test.dart`), not to new files, because the brief's allow-list names only those files. See Questions.
- Hash check: the test asserts `isNot(solo.hashCode)` for a result equal except for `isTeam`. I did not print the hash values; the assertion relies on `isTeam` being mixed into `Object.hash`.
- Doc comment for `isTeam` is the brief's wording, expanded slightly to say what a solo round is ranked by.

### Self-check (review-rules part A)

1. Host setups: this is a data-type flag set by the puzzle match. Covered by `match_round_test.dart` split 1v1 and 2v2 (isTeam true), solo and one-board team (isTeam false). No host UI reads the flag yet (t1b does).
2. Kept state: none. `RoundResult` is a value; nothing starts or ends. Covered by the existing "a result is a value" test, still passing.
3. Combination with pause, host away, "Get ready", dropped link, results, leaving: not applicable; the flag is set once when the match result is built.
4. Stayed inside the allow-list: yes, the four files listed below.
5. Stops: none needed.
6. Looks: no UI change; not applicable.

## Hand-over

Files changed:

- `packages/game_kit/lib/src/round_result.dart`: added `this.isTeam = false` ctor param, documented `final bool isTeam`, and included it in `==` and `hashCode`.
- `packages/puzzle_game/lib/src/match.dart`: added `isTeam: format.split,` to the `RoundResult(...)` built after `draw:` (line 324). File is now 341 lines.
- `packages/game_kit/test/round_result_test.dart`: two new tests: isTeam defaults to false and is kept when true; results equal except isTeam are not equal and their hashCodes differ.
- `packages/puzzle_game/test/match_round_test.dart`: two new tests: a 1v1 and a 2v2 have isTeam true; a solo match and a one-board `team` match have isTeam false.

Checks:

- `tools/mine.sh` before the change: FAILED as expected (undefined `isTeam` in the four test-file compile steps).
- `tools/mine.sh` after the change: `OK 9 tests packages/game_kit`, `OK 9 tests packages/puzzle_game`, `RESULT: ok`.
- `dart analyze` on the four changed files: `No issues found!`.
- `tools/check.sh` not run (as instructed; the runner does it).

Values for the expectations:

- 1v1 (`p1` left, `p2` right, `p1` places both pieces): `isTeam` true.
- 2v2 (`p1`, `p2` left; `p3`, `p4` right; `p1` places both pieces): `isTeam` true.
- Solo (`p1` left only, both pieces placed): `isTeam` false. `MatchFormat.of` gives solo.
- One-board team (`p1`, `p2` both left, both pieces placed): `isTeam` false. `MatchFormat.of` gives team, so `format.split` is false.

## Questions

1. G9 says new tests go in a new file, but the brief's allow-list names the existing `round_result_test.dart` and `match_round_test.dart`. I followed the brief. Should the next job move these into new files?
2. Does t1b need `isTeam` on a non-puzzle game's result too? Arena and bumper keep the default (false), which matches the brief's "bumper is solo", but this was not checked against arena's own team modes.

## Suggestions

- Consider a `RoundResult` test that asserts the hash values differ by a fixed expectation instead of `isNot`, only if the team wants stronger evidence than the inequality.

## Commit message — a draft

Add an explicit per-round team flag to RoundResult

RoundResult gets isTeam (default false), included in == and hashCode.
The puzzle match sets isTeam from format.split, so split 1v1 and 2v2
rounds are team rounds; solo and one-board team rounds are not.
Bumper and arena keep the default (solo). No wire or save change:
RoundResult is not serialized. Tests were written first and failed on
the old code.

## Status row

stop3b t1a: RoundResult.isTeam added (default false, in ==/hashCode) and set by the puzzle from format.split; tests pass (game_kit, puzzle_game). Open: t1b reads the flag in the City night (not started).

## Delete

- none
