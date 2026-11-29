# stop3b wave 4 review: f2, rw2, f3 (read-only)

## Summary

Verdict: needs Claude
Counts: 3 must, 2 should, 3 could
1. city_night_provider_test.dart:145-171: the three co-op pay tests pass on the old code, so they do not prove the match change.
2. night_adapter_test.dart:69-70, local_shop_panel_test.dart:143-161: f2's brief-required mutation check was not run; its new assertions, including the wave-2 points-0 must, are unproven.
3. stop_view_test.dart:319: line is over 120 columns, so the format check fails as committed.

## Findings

- **must** packages/party_host/test/city/city_night_provider_test.dart:145 The three co-op tests (145, 154, 163) pass on the old code: `city_night_provider.dart` and `match.dart` are not in the path, since `_teamRound` builds `isTeam: true` results itself → drive a one-board co-op match through `PuzzleMatch` into `recordRound` so it fails on the old `match.dart`, or delete them (the match tests at `match_round_test.dart:107` and `:117` already fail on the old code).
- **must** packages/party_host/test/city/night_adapter_test.dart:70 f2's brief required each new assertion to be checked against a temporarily broken lib line; f2 says "Not done", so `{'ben': 2, 'ann': 1}` is hand-computed only → in a job allowed to touch lib, break `night_adapter.dart:40` (listed order) and confirm this test fails, then do the same for `local_shop_card.dart` (Opacity at line 98, `selected` at line 68) and restore.
- **must** packages/party_host/test/city/stop_view_test.dart:319 The line is 121+ columns (`expect(_bannerLines(tester), [ShopText.roadCrewBanner('Name1'), ShopText.roadCrewBanner('Name4')], reason: why);`), so the dart format check fails, though rw2's report says mine.sh is OK → run `dart format` on the file and wrap the call.
- **should** packages/party_host/test/city/stop_view_test.dart:355-359 The brief asks that every text be at least 12 real dp, but the loop only checks Texts under `stopRoadCrewBanner`; the seat rows (`stopSeat-<id>`) are not checked → also loop the `stopSeat-*` Texts in the 1200x540, 960x600, 960x540 and tiny frames.
- **should** packages/puzzle_game/lib/src/match.dart:323 Co-op winners are now all the players in `round.winners`, and several lib readers take `winners` (`packages/party_host/lib/src/night/round_results.dart:42`, `night_state.dart:293`, `ui/arena_results.dart:253`); no test covers a results screen for a one-board team round, and f3 says it was "not checked visually" → have Claude check which screen shows such a round, and add a results test or record the gap.
- **could** packages/puzzle_game/lib/src/match.dart:323 `if (format == MatchFormat.team ? coOpWon : winner != null && p.side.side == winner)` mixes `?:` and `&&` inside a collection-if, so it reads only with precedence in mind → name `final isWinner = ...` before the map literal.
- **could** packages/party_host/test/city/stop_view_test.dart:330-338 The no-banner test passes on the old code by construction (there was no banner); the review rule calls a new test that passes on old code a must, so this one is a negative guard → Claude decides; keep it and say in its name that it is a guard.
- **could** packages/party_host/test/local_shop_panel_test.dart:150 f2's self-check line 3 says the grey check runs "with pickedId and without"; the test calls `_pump(tester, look, f)` only, so one configuration → correct the self-check or call `_pump` with a pickedId too.

## Decisions to confirm

- match.dart:326 `isTeam: format != MatchFormat.solo` makes a one-board team round a team round; the only lib reader of `isTeam` is `city_night_provider.dart:38`, so the pay change is contained (owner Q3 A).
- match.dart:289 and :323: a co-op win gives `winners` = all players while `winner` stays null (doc at match.dart:66-67 is still true). Any reader of `winners` sees the change (see the should above).
- city_stop_view.dart:213 the roadCrew case sits above the openedGate and saved cases, not only above builds. The brief said "before the builds case". Safe if a roadCrew reveal never has openedGate or saved; stop_cards.dart:65-67 says an openedGate or saved reveal has no builds, but does not say the two cannot be set together.
- city_stop_view.dart:179-189 the banner sits at the top of the scrolling area (disclosed by rw2, and the reason, a 2.4 px overflow, is credible).
- local_shop_panel_test.dart:28 tolerance 1e-6 (f2 reports all looks pass; not re-run here).
- rules_test.dart:148 rename to 'teamDrawBolts is 2 Bolts' is per brief; the name states the value, not the rule.

## Could not check

- No tests, analyze or format were run (read-only review); the PASS/FAIL results of the workers are not reproduced. `run-findings.md` has no entry for this wave.
- match_round_test.dart:117-124: 20 frames at 1/60 s is 0.33 s, below `timeLimitS: 1`; whether the time-up happens depends on the step of the `drive` helper used by that file, which I did not find. The runner's pass is the evidence.
- match.dart:289 reads `s.game.result?.finished`; outcomeFor reads `sides[side]?.finished` (match.dart:80). Probably the same PuzzleResult; `MatchSide.game.result` was not traced.
- local_shop_panel_test.dart: the brief says "each disabled card"; which cards `_cards(3)` disables was not read, so only the road card is checked.
- The results screens behind the `winners` readers were not traced beyond grep.
- Visual looks and devices: none checked.
- Docs: the jobs changed no docs apart from their reports; `docs/design/party-night.md` and other one-board mentions were not checked.

## Commit message — a draft

Review wave 4 jobs f2, rw2 and f3: findings only

Read-only review of the wave 4 diffs against their briefs and the
coding and review rules. Findings are in the stop3b wave4 review
report. Three must findings are open: the co-op city tests pass on
the old code, the f2 mutation check was not run, and stop_view_test.dart:319
is over 120 columns. No code changed.

## Status row

stop3b wave 4 review: f2, rw2, f3 reviewed, verdict needs Claude (3 must: co-op city tests pass on old code, f2 mutation check not run, stop_view_test.dart:319 over 120 cols); open: fixes and a results-screen check for one-board team rounds.

## Delete

- none
