# plan1 p1 report: system test plan, regression cases C1-C19

## Summary

- Changed `docs/test/system-test-plan.md`: new section "2c. Regression cases since cityS1 (added Dec 2)" after 2b (Party feel), with one intro line, the table `| Id | Play | Must see | From batch | Automated? |` for C1..C19 in brief order, and the line "guards1, tools6, docs1, tune5: no gameplay change; regression only."
- Section 0 "Last updated" set to "2026-12-02 (branch m17; regression cases C1-C19 added in plan1)". Nothing else in section 0 changed. Section 6 (per-build text and table) not touched (job p2).
- No Dart changes, no test code.
- Automated? results (checked by Grep of `group(`/`systestWidgets(`/`testWidgets(` titles in `packages/party_host/test/systest`):
  - Covered: C2 `stop_drop_rejoin_test.dart`, C3 `stop_lock_hold_wire_test.dart`.
  - Partly: C1 `phone_host_night_test.dart`, C4 `night_end_restart_test.dart` (crown, not the wording), C5 `gate_test.dart` (banner and gate only), C10 `night_grace_save_test.dart`.
  - Not automated yet: C6, C7, C8, C9, C11 (file not located), C12, C13, C14, C15, C16, C17, C18, C19 (file not located).
- Batch names in section 2c (Grep, all present): remoteshop1a, remoteshop1a2, audio6a, hud4c, flow4b. flow4b is named in the From batch of C4, C5, C14 and C18, as the brief asked.
- Hint file paths were confirmed to exist with Glob; the line numbers from the brief were cited as given and not re-checked against the code.
- Test counts: none run (docs only). `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`, run once after the final edit (no fix was needed).

## Decisions

- Table cell wording: "partly:" marks a case where a test covers only part of the Must see; the brief's "not automated yet" is used when unsure.
- C2 and C3 are marked fully covered by title only; the exact 2 s and 30 s numbers are not asserted by the title, so they may need a closer look.
- C1 and C10 partial matches were chosen from test titles only; confirm the body of each test if the owner wants strict matching.
- Hint paths: I wrote the full repo-relative path where Glob found the file (`packages/party_host/lib/src/...`, `packages/connection/lib/src/choice_round.dart`) and the bare file name where a row already had the path in an earlier cell.
- Section order: COMMON.md asks for the report to end with `## Hand-over`; the brief asks it to end with the three sections below. I put the Hand-over before them so both hold.

## Blocked

- None. Refused commands: none.

## Self-check (review-rules part A)

1. Host setups: docs only; nothing to test. Not applicable.
2. Kept state: not applicable (docs).
3. Combinations with pause, away, Get ready, drop, results, leaving: not applicable (docs). The plan rows point at these cases for the next run.
4. Stayed in allow: yes (`docs/test/system-test-plan.md`, this report).
5. Stop rather than overstep: C11 and C19 have no located file; recorded as "file not located", not guessed.
6. Looks: not applicable (docs).

## Hand-over

- Next: job p2 (section 6 per-build text and table). The plan's section 0 "Last full system run" still says "None yet" as the brief asked.
- Open questions for the owner are in the Questions list of the summary.

## Questions

1. C11 (phone stays awake while joined) and C19 (Escape on the Last round screen): which file holds them? Neither was located.
2. C1, C4, C5 and C10 are "partly" by title. Should the owner want strict matching, these need new tests (new file, per the rules).
3. C6 to C9 and C12 to C18 are "not automated yet": is that the right order for the next batch of tests?

## Commit message — a draft

Docs: system test plan section 2c, regression cases C1-C19

Adds section 2c to docs/test/system-test-plan.md: a table of 19 regression
cases for the batches built after cityS1 (remoteshop1a, remoteshop1a2,
audio6a, hud4c, flow4b), with the systest file that covers each case or
"not automated yet". Section 0 "Last updated" now records the plan1 change.
No code or test changes; section 6 is left for the next job.

## Status row

Done: system test plan section 2c lists regression cases C1-C19 for the batches since cityS1 (2 covered, 4 partly, 13 not automated yet); section 0 "Last updated" set. Open: section 6 per-build text (job p2); C11 and C19 file not located; no full run yet.

## Delete

- none
