# Wave 1 (plan1 p1) review

## Summary

- Verdict: small fixes. Scope: the one commit e31ab81c (docs/test/system-test-plan.md section 0 and new 2c) and p1-report.md. No Dart changed.
- Counts: must 0, should 5, could 4.
- 1. C2 (line 126) is marked covered, but `stop_drop_rejoin_test.dart` tests only the default Save of an away phone, not a save the player made.
- 2. Hint cites are wrong: `stop_controller.dart:8` (C2, C3) and `city_stop_panel.dart:8` (C15) are import lines; the 2 s hold is at `stop_controller.dart:28`.
- 3. C11 (line 135) says "file not located", but `packages/party_host/lib/src/keep_awake.dart` exists, with `packages/party_host/test/keep_awake_test.dart` (not in systest).
- Diff has two hunks only (section 0 "Last updated" row and new 2c); section 6 is untouched. Other brief items checked by Grep only where listed below.

## Findings

- **should** docs/test/system-test-plan.md:126 C2 is marked covered by `stop_drop_rejoin_test.dart`, but its titles ("gets Save at the close", "misses the stop: Save by default") test the default Save, not a save the player made on an away phone → mark it "partly" and name what the title covers, or add a test for the made save.
- **should** docs/test/system-test-plan.md:126 hint `packages/party_host/lib/src/city/stop_controller.dart:8` is `import 'dart:math';`; the 30 s away grace is `hostGraceS` at `packages/connection/lib/src/server_game_host.dart:55` → cite that line.
- **should** docs/test/system-test-plan.md:127 hint `stop_controller.dart:8` is an import line; the 2 s hold is `lockInHold` at `stop_controller.dart:28` → cite line 28. The title "closes by itself after the hold" does not assert 2 s, so say "partly" or name the body check.
- **should** docs/test/system-test-plan.md:139 hint `packages/party_host/lib/src/ui/city_stop_panel.dart:8` is an import line (`import '../city/city_audio.dart';`) → Grep the "Build is greyed" text and cite that line.
- **should** docs/test/system-test-plan.md:135 "(file not located)" for C11 is wrong: the wake code is `packages/party_host/lib/src/keep_awake.dart` (KeepAwakeNotifier, line 31) with `packages/party_host/test/keep_awake_test.dart` → name the code file in the Must see cell and write "not in systest (unit test keep_awake_test.dart)" in Automated?.
- **could** docs/test/system-test-plan.md:134 C10 says "still ends the night", but the matched test (`night_grace_save_test.dart`) checks "the night goes on with a greyed row" → confirm the wording with the owner, and align the Must see text with what the test checks.
- **could** docs/test/system-test-plan.md:139 "greyed" is British spelling; the brief asked American English → "grayed" (check the UI string too).
- **could** docs/test/system-test-plan.md:143 "(file not located)" sits in the Must see column; the brief did not ask for it there → move it to Automated? or drop it. No "Last round" text exists in packages/party_host/lib (Grep); Escape handling is at `packages/party_host/lib/src/ui/game_screen.dart:152`, if the owner wants that cited.
- **could** docs/test/system-test-plan.md:128 C4's "Closest to the Plaza" literal is `packages/party_host/lib/src/text/night_text.dart:59` (crownPlaza); the hints `champion.dart:51` and `night_scoreboard_widgets.dart:55` were not checked → cite night_text.dart:59 for the wording.

## Decisions to confirm

- C2 and C3 marked covered by title only (worker's own Decisions list it): the title does not assert the made save or the 2 s; confirm the mark.
- "(file not located)" text placed in the Must see column for C11 and C19: not listed in the worker's Decisions, so it is a hidden decision.
- Hint line numbers were cited without a Grep check (worker says so); at least three are wrong (see findings).
- C1, C4, C5, C10 marked "partly" from titles only; a body check would settle them.

## Could not check

- tools/mine.sh result in p1-report.md (`RESULT: ok`): not re-run; docs-only, so no test counts to verify.
- docs/briefs/m17/plan1/run-findings.md: does not exist, so no run findings were read.
- Test bodies (2 s, 30 s, "game 1" in C10): only titles were checked, by Grep.
- Hint line numbers not listed in the findings (e.g. champion.dart:51, party_night.dart:78 is a doc comment in the area, not the grace logic): not checked.
- The `.dart` systest folder was read by title only; no test was run.

## Commit message — a draft

Docs: review of wave1 plan1 (system test plan 2c)

Records a read-only review of the plan1 p1 change to docs/test/system-test-plan.md.
Findings: C2 is marked covered by a test that checks only the default Save; hint
line numbers in C2, C3 and C15 are import lines; C11 says "file not located" while
keep_awake.dart exists. No code or plan changed by this review; fixes go to a new brief.

## Status row

Done: wave1 plan1 p1 reviewed (9 findings: 0 must, 5 should, 4 could); report at plan1/wave1-review-report.md. Open: fixes to section 2c (C2, C3, C10, C11, C15, C19 and the C4 wording and "greyed"), owner to confirm C10 wording.

## Delete

- none
