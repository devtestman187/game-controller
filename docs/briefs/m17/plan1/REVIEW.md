## Summary

Verdict: one fix batch (docs only: docs/test/system-test-plan.md, plus one line in docs/review-rules.md). No code changed in the run; no Dart, no test.
Counts: must 0 · should 8 · could 6. Inputs: wave1 and wave2 review reports, p1 and p2 reports, run.log, the committed diff (10 files, docs only). run-findings.md, REVIEW-VERDICTS.md and plan1/STATUS.md do not exist.
Top five:
1. C2 (plan :126) is marked covered, but both stop_drop_rejoin_test.dart titles (:117, :148) test the default Save only.
2. C11 (:135) and C19 (:143) say "(file not located)"; both files exist (keep_awake.dart:31; last_round_beat.dart:6). The text came from the brief p1.md:15 and :17, so the brief is wrong too.
3. Hint cites in C2 and C3 (:126, :127) point at the import on stop_controller.dart:8; the grace is :24 and the 2 s hold is :28.
4. "emu1" (:224, :233) and "the gate" (:224) are used but defined nowhere.
5. Corrections to wave1: its "no Last round text exists" is false (night_text.dart:51), and its C2 grace pointer (server_game_host.dart:55 hostGraceS) is the host round grace, not the stop's grace (stopGrace, stop_controller.dart:24).
Questions only the owner can answer: see Open questions (emu1 meaning, "gate" meaning, C10 wording, C19 Escape location).

## Findings

- **should** docs/test/system-test-plan.md:126 C2 is marked covered by stop_drop_rejoin_test.dart, but its titles (:117 "gets Save at the close", :148 "misses the stop: Save by default") test only the default Save, not a save the player made on an away phone → mark it "partly" and name the default-Save check, or add a new test for the made save (from: wave1)
- **should** docs/test/system-test-plan.md:126 hint `packages/party_host/lib/src/city/stop_controller.dart:8` is `import 'dart:math';` → cite `stop_controller.dart:24` (`stopGrace`, 30 s); do not use wave1's `server_game_host.dart:55`, which is the host's round grace `hostGraceS` (from: wave1, corrected)
- **should** docs/test/system-test-plan.md:127 hint `stop_controller.dart:8` is an import line; the 2 s hold is `lockInHold` at `stop_controller.dart:28` → cite line 28; the title "closes by itself after the hold" does not assert 2 s, so mark "partly" or name the body check (from: wave1)
- **should** docs/test/system-test-plan.md:135 C11 "(file not located)" is wrong: `packages/party_host/lib/src/keep_awake.dart:31` (KeepAwakeNotifier) exists → name it in Must see and write "not in systest (unit test keep_awake_test.dart)" in Automated?; fix the same claim in docs/briefs/m17/plan1/p1.md:15 so a later brief does not repeat it (from: wave1; cause in p1.md)
- **should** docs/test/system-test-plan.md:139 C15 hint `city_stop_panel.dart:8` is an import, and the file has no "Build is greyed" text (its "Build" hits are at :94, :154, :205, :232, :244) → cite `packages/party_host/lib/src/ui/local_shop_panel.dart:75` (the greyed reason) and the widget test `packages/party_host/test/local_shop_panel_test.dart:293`, and say "not in systest" rather than "not automated yet" (from: wave1; wave1's "grep the text" step was wrong)
- **should** docs/test/system-test-plan.md:143 C19 "(file not located)" is wrong: the full-screen Last round beat is `packages/party_host/lib/src/ui/last_round_beat.dart:6` ("Last round: double points!"; banner text at `packages/party_host/lib/src/text/night_text.dart:51`). Escape is not handled in last_round_beat.dart (Grep: no match), so locate the Escape handler before writing the row → cite last_round_beat.dart:6 and the Escape handler; fix p1.md:17 too (from: wave1, which wrongly said no Last round text exists; from: p1)
- **should** docs/test/system-test-plan.md:224 "emu1" is used in the plan (:224, :233) but defined in no document (Grep of docs/: only the plan, p2.md, p2-report.md) → define it once where first used (what it is and who sets it up), or link to its definition (from: wave2)
- **should** docs/test/system-test-plan.md:224 "the gate" records the emulator-blocked result, but no gate is named, and "gate" is a game term elsewhere in the plan (wave2 cites :112; not read by me) → name the check the gate is (e.g. "the batch review"), in both :224 and :233 (from: wave2)
- **could** docs/test/system-test-plan.md:128 C4 hint `champion.dart:51` was not checked; the literal "Closest to the Plaza" is `packages/party_host/lib/src/text/night_text.dart:59` (crownPlaza) → cite night_text.dart:59 (from: wave1)
- **could** docs/test/system-test-plan.md:134 C10 Must see says "The night still ends", but the matched test night_grace_save_test.dart:48 checks "the night goes on with a greyed row" → align the Must see text with the test title, after checking party_night.dart:78 (from: wave1; the wording comes from p1.md:15)
- **could** docs/test/system-test-plan.md:222 and :224 "test/systest" has no package path → write `packages/party_host/test/systest` (from: wave2)
- **could** docs/test/system-test-plan.md:224 "the full check" is not the name used in the table; the paragraph at :220 calls it "the uncached check (`tools/check.sh`)" → use one name in both places (from: wave2)
- **could** docs/test/system-test-plan.md:232 and :233 the Who values "verify" and "agent, after emu1" are roles not defined in the plan → define them in the section 6 intro (from: wave2)
- **could** docs/review-rules.md:52 part D lists severities `must | should | later`, but the review briefs and reports (run-review.md, wave1 and wave2 reports) use `must | should | could` → add `could` to part D or change the briefs; one vocabulary (from: across jobs)

## Open questions

1. C2 and C3: keep "covered" or mark "partly"? Suggested: "partly" until the test bodies are read (wave1 and p1 both marked them from titles).
2. C10: which wording is right, "the night still ends" (brief) or "the night goes on with a greyed row" (test title)? Suggested: the test's wording, after reading party_night.dart:78.
3. C19: where is Escape handled on the Last round screen? Suggested: look in last_round_beat.dart's caller; wave1's game_screen.dart:152 is unverified.
4. "emu1": what is it, and who sets it up? Suggested: a one-line definition in section 6 (the emulator host on this PC, owned by the owner).
5. "the gate": which check is meant? Suggested: "the batch review".
6. p2 placement: the two new paragraphs sit after the whole paragraph, not directly after the sentence. Suggested: keep it (p2 already disclosed it).
7. "greyed" vs "grayed" (wave1 asked for "grayed"): the code, tests and plan use "greyed" (34 hits in packages/). Suggested: keep "greyed" and drop wave1's finding.
8. C11 and C15 are "not automated yet" in the plan, but unit or widget tests exist (keep_awake_test.dart; local_shop_panel_test.dart:293). Suggested: count them as "not in systest" in the status row (2c shows "13 not automated yet", which is overstated).

## Numbers against targets

- Stop timings in the plan match the code: 30 s `stopDuration` and `stopGrace` (stop_controller.dart:20, :24), 2 s `lockInHold` (:28). No miss.
- Run timing: run.log starts 16:25:22, last review line 16:31:43 (about 6 min 21 s), within RUN_MAX_MIN=45. Preflight 86 s, p1 worker 1 min 36 s, p2 worker 53 s. No target was stated for these in the files read.
- Test counts: none (docs only). tools/mine.sh in p1 and p2 reports: RESULT ok, 0 packages tested.
- The plan's 14 min uncached check (826 s at m17.1) is a plan figure, not a target in the files read.

## Could not check

- Hand-fixes: no HAND-FIX line in docs/briefs/m17/plan1/run.log (Grep); no fix job ran, so no tests-first proof is needed.
- Unverified fixes: none (no code changed; "Fixed, unverified" does not apply).
- docs/briefs/m17/plan1/STATUS.md and run-findings.md, and docs/briefs/m17/plan1/REVIEW-VERDICTS.md: do not exist; not read.
- docs/briefs/m17/STATUS.md (the plan's "Resume line"): not read.
- docs/test/system-test-plan.md:112 ("gate winner"), :222 Grep wording, and the test bodies of C2, C3, C10 (only titles were read): not read.
- Wave1's pointers not checked by me: game_screen.dart:152, champion.dart:51, party_night.dart:78, keep_awake_test.dart, night_adapter.dart:74: not read.
- city_stop_panel.dart:8: inferred from a Grep, not read directly.
- docs/worker-extract.md: not read (the brief did not name it).
- No test, analyzer or mine.sh run was needed or done: the run changed docs only.

## Commit message — a draft

Docs: review of the plan1 run (system test plan 2c, section 6)

Reviews the plan1 run as one change: the regression rows in section 2c and the
per-batch rule in section 6 of docs/test/system-test-plan.md. Findings: C2 is
marked covered by title-only tests; hint lines in C2, C3 and C15 are import lines;
C11 and C19 say "file not located" though keep_awake.dart and last_round_beat.dart
exist; "emu1" and "the gate" are undefined. No plan or code changed by this review;
the fixes go to one new docs brief.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

Done: plan1 run reviewed (wave1, wave2, p1, p2 and run.log): 0 must, 8 should, 6 could; report at docs/briefs/m17/plan1/REVIEW.md. Open: one docs fix batch (C2, C3, C4, C10, C11, C15, C19 rows; emu1, gate and verify terms; review-rules.md:52 severity words); owner to answer 8 questions.

## Delete

- none
