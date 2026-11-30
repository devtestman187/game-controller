# flow4b wave 1 review (s1, s2, s3) — report

## Summary

Verdict: needs Claude
Counts: must 0 · should 7 · could 5
Top 3:
1. The reveal hold ignores the night's pause, so a pause during the 3.9–20 s reveal does not stop it (city_stop_provider.dart:183).
2. The spec-literal overtake makes the first tile of most seats "pass" a rival still at 0 (stop_reveal_steps.dart:88).
3. A Build card with no tiles left and Bolts short reads "Need 3 Bolts, you have 1" instead of "Road is finished" (local_shop_panel.dart:70).
Checks: none run (read-only review; tools/mine.sh and analyze not run).

## Findings

- **should** packages/party_host/lib/src/ui/local_shop_panel.dart:70 `_reasonFor` takes "Road is finished" only when Bolts cover the cost, so a Build with no tiles left (stop_cards.dart:43-53 keeps the cost when `tilesLeft` is 0) and Bolts short reads "Need 3 Bolts, you have 1" → carry the reason from the card builder in stop_cards.dart and test tilesLeft 0 at 1 Bolt (local_shop_panel_test.dart:228-230 covers only Bolts at or above cost).
- **should** packages/party_host/lib/src/night/city_stop_provider.dart:183 `_holdReveal` waits on `nightScheduleProvider`, a plain timer factory (night_flow_provider.dart:15), and the stop's pausable is removed only after the hold (line 159), so a pause during the reveal does not hold it, and no test covers pause during the reveal → hold the reveal through the pausable and add a test for pause during the reveal.
- **should** packages/party_host/lib/src/city/stop_reveal_steps.dart:88 `_passedId` counts a rival still at 0 as passed by the first tile (SPEC.md:21, literal), so most first tiles show "X passes Y!" → decide the rule (see Decisions) and add a test for the chosen one.
- **should** packages/party_host/lib/src/night/city_stop_provider.dart:133 `before` is captured at the start of `run()`, not before `commitStop` as the brief says, and no test asserts that `before` excludes the stop's builds → assert `shown.before.tilesBuilt` equals the pre-stop counts in city_stop_mount_test.dart near line 174.
- **should** packages/party_host/test/local_shop_panel_test.dart:13 `_frames` has 1200x540@0.667, 960x600@1.333 and 960x540@2.0; brief item 5 asks for 640x360 too, and the report does not mention it → add 640x360 to `_frames` and say so in the report.
- **should** docs/briefs/m17/flow4b/s3-report.md:3 the tests were written in the same pass as the lib and never run against the old code, though the brief says tests first → run the new behaviour tests on the base and report the result, or say which cannot compile there.
- **should** docs/briefs/m17/flow4b/s3-report.md:1 has no self-check (review-rules part A, items 1–6) and no Summary → add the six lines, each with its test (item 1 names the TV and phone host setups; item 2 the kept `bolts`/`road` state).
- **could** packages/party_host/test/night_scoreboard_escape_beat_test.dart:84 "no route popped" cannot be seen with one route (maybePop on the root returns false and PopScope blocks it), and s2-report.md "Decisions" says otherwise → drop that claim; the dialog check at line 83 is the one that fails without the fix.
- **could** packages/party_host/test/systest/city_night_frame_test.dart:124 the expected hold is recomputed with the same `revealSteps` and `revealHoldFor` the provider uses, so it cannot catch a wrong formula → keep the literal 3900 in city_stop_mount_test.dart:174 as the check, and drop or pin the recomputation with literals.
- **could** packages/party_host/lib/src/city/stop_reveal_steps.dart:70 `revealHoldFor` returns ms with no unit in its name (guidelines §4) → rename to `revealHoldMsFor` if the brief allows; the brief names it.
- **could** packages/party_host/test/local_road_strip_test.dart:117 the "Up to here" pill is checked only to sit left of the Plaza, not over the last planned tile (cell 4) → assert it is nearest cell 4.
- **could** packages/party_host/test/city/city_stop_mount_screen_test.dart:60 is a moved test that passes on the old code (run-findings.md lines 39, 58, 77, 96), exempt by the s1 brief → no change; the 3 s floor for a stop with no tiles (city_stop_provider.dart:175, `max`) has no test of its own, only the re-derived check at city_night_frame_test.dart:124.

## Decisions to confirm

- stop_reveal_steps.dart:70-74 — a reveal over 20 s is cut, not sped up (s1 decision 3; SPEC.md:22 says the steps speed up). 40 tiles give 27300 ms of steps, held 20000 ms, so the view will be cut short once it is wired.
- stop_reveal_steps.dart:88 — the tie-at-0 overtake rule (SPEC-literal); it makes most first tiles show a pass callout and adds 900 ms each. Owner's call.
- city_stop_provider.dart:133 — `before` taken at the start of `run()` (s1 decision 1). It contradicts the brief's "before commitStop"; guidelines §11 says to stop and report such a case, and s1 chose to continue.
- city_stop_panel.dart:132 — stud and token share one colour in the host's own shop strip (s3 Q3), so a token on a built tile is two dots of one colour.
- night_scoreboard_screen.dart:148 — Escape with the stop panel up still opens the leave dialog (s2 Q2); unchanged here, and the brief did not ask for it.

## Could not check

- Whether every card fits at 1200x540@0.667 with the real font (s3 Q1); the test font is as wide as it is tall. The strip's text under the TV look.
- Whether Flutter's default Escape handling does anything under the beat: the SDK source is not readable from this worktree.
- The s2 base-run failure, the s1 and s3 test counts, and analyzer results: not re-run (read-only job). run.log line 23 says tools/review.sh FAILed after this wave; its log is not in this worktree, so the cause is unknown.
- Test order (tests before lib) for s1 and s2: the commits are not inspected beyond the diff.
- Line lengths: a grep found no line over 120 columns in the changed Dart files.

## Commit message — a draft

Review of flow4b wave 1 (s1 s2 s3): findings only

Read-only review of the three commits against the coding guidelines, the review
rules and their briefs. No code or test changed; the report lists seven should
and five could findings, most of them about the pause during the reveal hold, the
tie-at-0 overtake rule, the "Road is finished" reason and the missing before-board test.
The report is the only file added.

## Status row

flow4b wave 1 review (s1–s3): needs Claude, 0 must / 7 should / 5 could. Open: pause during the reveal hold, tie-at-0 overtake rule, reason text on a finished road, before-board test, 640x360 frame, s3 tests-first and self-check.

## Delete

- none
