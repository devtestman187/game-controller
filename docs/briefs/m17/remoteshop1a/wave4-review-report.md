# Wave 4 review: j5 (crowned row shows why) and j6 (gate banner at the reveal)

## Summary
- Verdict: **needs Claude** (1 must, 5 should, 6 could).
- Must: the j5 report has no Part A self-check.
- Should: j5 put its new tests in existing files with no proof they fail on the old code; the shared-winner overflow at 640x360 was left untested by choice; j6's long-name test uses sizes other than the brief's.
- Top three: (1) j5-report.md has no self-check, (2) j5 tests in existing files, against G9, with no fails-on-old-code proof, (3) the three-shared-winner overflow at the 640x360 phone host is not tested and not decided.
- Runner evidence (run.log, 19:26 to 19:33): tests-first ok for both j6 new files; combined check passed; both commits landed.

## Findings
- **must** docs/briefs/m17/remoteshop1a/j5-report.md:37 The j5 report has no review-rules part A self-check (six lines with tests), and goes straight from Questions to the commit draft → add the six one-line answers with the test that shows each.
- **should** packages/party_host/test/champion_test.dart:114 j5's new tests sit in three existing files (champion_test, night_final_test:128, night_scoreboard_champions_test:112), against G9 "new tests in a NEW file", and run.log has no "fails on the old code" line for any j5 test → move them to a new file and check they fail on the old code with tools/mine.sh, or stop and report the conflict with the brief's allow list.
- **should** packages/party_host/test/night_final_test.dart:252 The brief asked for the all-looks run at TV 960x540, tablet 960x600 and phone 640x360 with no overflow; the loop runs only a one-winner Bolts case, and three shared winners overflow the 640x360 phone host by 24 px (j5-report.md:27) → Claude to decide: add the shared case at 640x360 with a fix or a stated limit, or accept the one-winner test in writing.
- **should** packages/party_host/test/city/stop_gate_reveal_test.dart:277 The long-name test runs at 640x360 and 1920x1080 (j6-report.md:20 calls the latter "TV"); the brief names TV 960x540 and tablet 960x600 → add 960x540 and 960x600 to the loop, or get Claude to confirm the device list.
- **should** packages/party_host/test/city/stop_gate_reveal_test.dart:274 Brief item 2 asks that a local-player target and an absent target be handled; no test covers either (city_stop_panel.dart:121-125 handles them, untested) → add one test for a host-phone rival and one for a rival id missing from the roster.
- **should** docs/briefs/m17/remoteshop1a/j6-report.md:26 The self-check says pause, host away, player away, "Get ready", dropped link, results and leaving keep unchanged paths, but no test pairs any of them with the gate lines (review rule A3) → add tests for at least a player away and the host away at the reveal, or write "not tested" for each pair.
- **could** packages/party_host/test/city/stop_gate_reveal_test.dart:217 "The gate marker stays on the map" is asserted as `rig.night.board.gate` (model state), not what the map draws (also :248) → assert the drawn marker, or name it as model state in the test.
- **could** packages/party_host/lib/src/ui/night_scoreboard_screen.dart:143 The scoreboard runs the City chain twice per build (finalChampions via champions(), then finalChampionReason via championResult() at :144); the brief said the reason comes from the result, never a second calculation → call championResult() once and derive both ids and reason from it.
- **could** packages/party_host/test/night_final_test.dart:266 The test name line is over 120 columns (121+ characters); j5-report says format is clean, which I did not verify → wrap the arguments as dart format does.
- **could** packages/party_host/lib/src/text/shop_text.dart:28 `gatePutOn`, `gateOpened` and `noGate` (:28-30) are public and have only `//` notes, no dartdoc (guidelines §10) → add `///` dartdoc, as the other members of ShopText have none either; that is the existing style, so this may be left for a later tidy.
- **could** docs/briefs/m17/remoteshop1a/j5-report.md:1 The report has no Summary block in its first 40 lines (run.log:278, which the runner logged) → add a Summary block.
- **could** packages/party_host/test/city/stop_gate_reveal_test.dart:254 The panel-level "map as big with a gate line as with none" test compares a remote winner (lines) with a host-phone winner (no lines), two different setups, so it cannot isolate the lines; the view-level test (stop_view_gate_test.dart:151) does → keep it as a smoke test and say so in its name, or drop it.

## Decisions to confirm
- city_stop_panel.dart:120 Lines are hidden only when the winner is on the host screen. A remote winner still sees the lines on the shared TV, which conflicts with the brief's "non-winners see" wording. Why: the decision is listed in j6-report.md:14 but not checked against the brief.
- stop_seat_column.dart:101-135 `_plan` ignores the gate lines, so with 8 seats on a short stacked column the lines can push the last rows below the fold (j6-report.md:33). Why: the brief asked for the map to keep its size, and this trades the rows' visibility for it.
- night_final_test.dart:252 Shared winners at 640x360 overflow by 24 px in an existing layout (j5-report.md:27), and the job tested one winner instead. Why: a brief-required case is open and needs Claude's decision.
- stop_gate_reveal_test.dart:29-37 The device list (800x360, 640x360, 1280x800, 1920x1080) comes from an owner note in the file, not from the brief's sizes. Why: the source of that note is not in the brief.
- G9 conflict (finding 2): the brief named existing test files, but the worker guidelines require new tests in a new file. The worker did not stop and report it.
- night_final.dart:30 `finalChampionReason` returns null until the night is over. This is not in j5-report.md; it is a benign choice but it is undocumented.

## Could not check
- I ran no tests, analyzer or formatter (read-only job). Evidence used: run.log for wave 4 (tests-first ok for the j6 files, combined check passed, both commits landed); no run-log proof exists for j5's tests.
- Whether the 640x360 three-shared overflow is pre-existing (j5-report.md:27 says so; not checked against the old code).
- Whether the `equalBolts` setup in night_final_test.dart:130-141 holds for every seed; it relies on `spend` and on p3 holding the fewest Bolts. It passes per the runner, and I did not read city_night's spend path.
- Whether dart format accepts night_final_test.dart:266 as is.
- Docs: j5 and j6 touched no docs (only their reports), so I did not check whether docs/ describe the crown text or the gate reveal.
- Whether the owner's device note behind stop_gate_reveal_test.dart:29 exists; I found it only as the comment in the file.

## Commit message — a draft
remoteshop1a wave 4 review: findings for j5 and j6

Read-only review of j5 (crowned row reason) and j6 (gate banner at the
reveal) against the coding guidelines, the review rules and their briefs.
Verdict: needs Claude. Findings cover a missing self-check in the j5 report,
j5 tests in existing files (G9), an open shared-winner overflow decision, the
device sizes and missing pair tests in j6. Only the report file changed.

## Status row
Wave 4 review done: j5 and j6 reviewed, verdict needs Claude (1 must, 5 should, 6 could); open: the j5 self-check, the j5 tests' home (G9), the shared-winner overflow decision, the brief's device sizes, and the untested pairs and target cases.

## Delete
- none
