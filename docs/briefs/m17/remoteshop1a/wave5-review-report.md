# Wave 5 review: f1, f2, f3 (commits 4c8eadb8 … 8724a371, base cbee7b82)

## Summary

Verdict: small fixes
Counts: must 6, should 3, could 3
1. Four lines over 120 columns, all in the files the jobs touched. f2 and f3 reports say titles were wrapped; the commits do not show it.
2. `_mount` in stop_gate_reveal_test.dart:100 takes six parameters (limit 5); f3 added the sixth.
3. The new (c), (d), (f) cases in night_start_replace_test.dart pass on the unchanged lib; the f1 brief exempts them, the review rule makes that a must. Claude decides.

## Findings

- **must** packages/party_host/test/city/stop_lock_hold_test.dart:219 The default-applied test title is 121+ columns; f2's report says it was wrapped, but the commit leaves it unwrapped → wrap the title as dart format does, text unchanged.
- **must** packages/party_host/test/city/stop_gate_reveal_test.dart:258 The new "smoke test: …" title is over 120 columns (f3 item 1) → wrap it as dart format does.
- **must** packages/party_host/test/night_final_test.dart:266 The title is still over 120 columns; f3's report says it was wrapped, but no commit in the range touches this file → wrap it as dart format does.
- **must** packages/party_host/test/night_start_replace_test.dart:308 The `RouteHandoff.replace(...)` line is over 120 columns, so the file is not dart-formatted (f1 item 4 asked for it) → run dart format on the file.
- **must** packages/party_host/test/city/stop_gate_reveal_test.dart:100 `_mount` now has six parameters (tester, look, device, isWinnerOnHostPhone, rivalName, isRivalListed), over the limit of five → move the three named options into a small value object, or pass the roster to `_mount` instead of `isRivalListed`.
- **must** packages/party_host/test/night_start_replace_test.dart:199 The new cases (c) frame arrow (199), (d) pause Quit before a record (208) and (f) pause Quit after a record (217) pass on the unchanged lib, so the review rule makes them a must; the f1 brief exempts them as guards → Claude to keep them with the exemption recorded, or to ask for a fail-first check. The same applies to the wire control arm at packages/party_host/test/systest/stop_lock_hold_wire_test.dart:62.
- **should** docs/briefs/m17/remoteshop1a/f1-report.md:1 The report has no part-A self-check (the six lines) and no Summary block, both asked by the review rules and the run notes → add both.
- **should** docs/briefs/m17/remoteshop1a/f3-report.md:1 The report has no part-A self-check and no Summary block → add both.
- **should** packages/party_host/test/night_start_replace_test.dart:124 `_pauseInRound` waits `Pausable.startGrace * 2` to get past the grace window; the f1 report says this wait fixed a flake, and nothing in the helper says why the wait is there → add a one-line comment that gives the reason (the Start press does nothing inside the grace window).
- **could** packages/party_host/test/night_start_replace_test.dart:199 Three labels repeat existing ones: "(c)" at 178 and 199, "(d)" at 187, 208 and 229, "(f)" at 217 and 262 → give the new cases their own letters.
- **could** packages/party_host/test/city/stop_lock_hold_test.dart:250 `rig.controller.changes.listen(...)` is never cancelled → keep the subscription and cancel it in `addTearDown`.
- **could** packages/party_host/lib/src/night/night_final.dart:42 `finalChampionReason` calls `finalOutcome(night, city, const [])`, which on a Quick night computes an empty champion set only to throw it away → give the reason its own small path, or pass the players through.

## Decisions to confirm

- The f2 wire control is a separate test (stop_lock_hold_wire_test.dart:62), not a second arm of the unlock test as the brief asked. Keep it separate, or move it.
- `_longNameSizes` (stop_gate_reveal_test.dart:43) adds 1920x1080 beyond the brief's 960x540 and 960x600. It keeps the old TV case, so it is harmless.
- stop_gate_reveal_test.dart:291 pins "P0" as the name of a rival who is not in the roster (the fallback from city_stop_panel.dart:92). A player reads that text on the TV, so it fails the kid-safe text rule (review B8). Decide the text, then fix the lib and the test together.
- stop_lock_hold_test.dart:260 (pause plus unlock) passes on the current hold. It catches a hold that ignores an unlock during a pause only if the stale hold then closes the stop, and no mutation run is recorded for it.
- night_final.dart:31 now runs the City champion chain before the night is over, where `finalChampionReason` used to return early. The results are the same and it is one extra call per build; mention it if the scoreboard is hot.

## Could not check

- No test, analyzer or `tools/mine.sh` run: the job is read-only and I changed nothing. The report's counts (1511, 67 and 16 tests, analyzer clean) are not verified.
- No mutation result for the wave 5 tests: MUTATIONS.md and run.log have no entry for f1, f2 or f3.
- Whether `Pausable` (used at night_start_replace_test.dart:124) is reachable through the `party_host.dart` export: not traced.
- `ChoiceRound.pick` (stop_lock_hold_test.dart:~262) was not traced to its definition.
- Line lengths were checked by grep for lines over 120 characters in the touched files only.
- No doc outside the briefs mentions the RouteHandoff export or the finalChampion helpers, so the docs check has nothing to compare against.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs(remoteshop1a): wave 5 review of f1 f2 f3

Read-only review of the wave 5 jobs against the coding guidelines, the review
rules and their briefs. Writes only wave5-review-report.md. Findings: six must
(four lines over 120 columns, a six-parameter test helper, and three new guard
tests that pass on the unchanged lib, which the briefs exempt), three should
and three could. No code changed.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

remoteshop1a wave 5 (f1 f2 f3) reviewed: small fixes. Open: 4 lines over 120 columns, _mount at six parameters, f1/f3 reports lack the part-A self-check, and Claude to rule on the guard tests that pass on the old lib.

## Delete

- none
