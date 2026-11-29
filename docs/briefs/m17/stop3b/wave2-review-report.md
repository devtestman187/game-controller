## Summary

Verdict: small fixes.
Counts: must 1 · should 3 · could 5.
1. must: `night_adapter_test.dart:66-70` passes on the old code (listed order gives the same answer), so it does not pin the "missing points count as 0" rule.
2. should: `local_shop_panel_test.dart:28` and `:180-189` accept a 48 dp tap target down to 47.95 dp, which loosens the brief's "at least 48 real dp".
3. should: the picked mark (`local_shop_panel_test.dart:135-136`) is checked through the widget's own `picked` flag, not through anything drawn or announced.
4. should: the disabled card is "greyed" in the code (`local_shop_card.dart:98`), but no test asserts the grey.

## Findings

- **must** packages/party_host/test/city/night_adapter_test.dart:66-70 The test "a player with no points entry counts as 0 points" passes on the old code: the old listed-order rule gives ann 1, ben 2, the same as the new one. → List ben first, `placeRound(['ben', 'ann'])`, expecting {'ben': 2, 'ann': 1}; the old code gives ben 1, ann 2, so the test then fails without the change.
- **should** packages/party_host/test/local_shop_panel_test.dart:28 `_toleranceDp = 0.05` lets a tap target or text be 0.05 real dp under the 48 / 12 dp floors (checks at lines 180-189), while the brief says "at least 48 real dp". → Use a float epsilon (1e-6) on the floor, not 0.05, so only rounding is forgiven.
- **should** packages/party_host/test/local_shop_panel_test.dart:135-136 The "picked card is marked" check reads `LocalShopCard.picked`, the flag the panel passes in, so it cannot fail if the tile draws no mark. → Also assert the tile's `Semantics(selected: true)` (e.g. `tester.getSemantics`), or its fill colour, for the picked card and not for the others.
- **should** packages/party_host/test/local_shop_panel_test.dart:109-116 The brief says a disabled card is "greyed"; the test checks only that taps are ignored. The grey (`Opacity` 0.45, `local_shop_card.dart:98`) is never asserted. → Add a check that the disabled card's ancestor `Opacity` is 0.45 in each look and frame.
- **could** packages/party_host/test/city/rules_test.dart:148 The test name "pays every player 2 Bolts a game, the last game included" asserts only `teamDrawBolts == 2`; the payout is tested in city_night_test.dart. → Rename to "teamDrawBolts is 2 Bolts" (or drop the test; the constant is covered by the payout tests).
- **could** packages/party_host/lib/src/city/city_night.dart:152 The doc says `ArgumentError` is thrown "when a [teamWinners] id is not in the night", but under `teamDraw` teamWinners is ignored and nothing is thrown. → Add "(not when teamDraw)" to that sentence.
- **could** packages/party_host/lib/src/city/stop_controller.dart:42 `listsChoices` has no reader in lib yet, but its doc and the `stopRoadworksId` doc in stop_cards.dart say offers are decided by it, in the present tense. → Word both docs as "will decide" until rw1 wires it.
- **could** packages/party_host/test/local_shop_panel_test.dart:47-55 `_pump` takes 7 parameters (tester, look, f, cards, pickedId, pickedCount, locked) against the 5-parameter guideline. → Pass the picked state as one small value object, or leave it and note it as test-only.
- **could** packages/party_host/test/city/stop_controller_test.dart:352 `noRound` takes three parameters that it never reads. → Name them `_` or give it no parameters via a typed `ChoiceRound Function(...)` alias.
- **could** packages/party_host/lib/src/city/city_night.dart:1 The file is now 378 lines, over the guideline's "about 300" (hard limit 400); the next change to City Rush will need a split. → Record as tech debt in code-health.md, not in this job.

## Decisions to confirm

- w2g2: the lock button is tappable with nothing picked (`local_shop_panel.dart:91`, `onLock`); the brief is silent, and the report leaves the check to the caller. Confirm, or the caller will have to guard it.
- w2g2: the panel test's body height is a guess, 420 frame px (`local_shop_panel_test.dart:22`); the brief said "body height". Confirm the real height once w2g3 mounts it.
- t1b: a solo drawn round is ranked by points and pays solo Bolts (`night_adapter.dart:39` with `city_night_provider.dart:47`); the brief did not say. Confirm.
- t1b: the city-level "nobody won, no draw pays 1" test was dropped from `city_night_test.dart` for the 500-line limit; the provider test at `city_night_provider_test.dart:128` covers the path. Confirm that is acceptable against brief item 1.
- t1b and rw0: their new tests went in existing files, as the brief said; the worker extract says new tests go in a new file. Confirm which rule holds (t1b-report Q1, rw0-report Q1).
- rw0: the tests were not run before the lib change (the brief said "run them first"; the job is exempt from tests-first). The report says so. Confirm the waiver.

## Could not check

- Did not run tests, `dart analyze` or `tools/mine.sh` (read-only review). `run.log` lines 47-49 show only exit code 0 for each job, with no test counts, so the runner's test evidence is not there to compare against.
- t1b makes a round solo unless `RoundResult.isTeam` is set. `packages/test_game/lib/src/arena.dart:220` and `arena_bumper.dart:216` build RoundResults without isTeam; I did not confirm whether those reach City Rush.
- Menu and TV looks were not seen; the look checks rely on `forEachLook` in the tests, which I did not run.
- Docs: no product doc in docs/ outside the briefs mentions the old "no place stat means team" inference (grep), so no doc needed a change.
