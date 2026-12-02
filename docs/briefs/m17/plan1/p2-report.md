# plan1 p2 report: per-batch rule in system test plan section 6

## Summary

- Added the per-batch rule to section 6 (Cadence) of docs/test/system-test-plan.md: two paragraphs after the "per-build list below is the target" paragraph.
- Added two table rows after the "Every batch" row, same five columns.
- Section 0 "Last full system run" still reads "None yet." Section 2c and other sections untouched. No Dart or test code changed.
- Decision: the brief says "directly after the sentence", but that sentence ends a paragraph that continues with "Today (2026-12-02) ...". I inserted the two new lines as separate paragraphs after that whole paragraph, so the sentence is not split mid-paragraph.

## Changed lines (docs/test/system-test-plan.md)

- L222: "Before each batch: its spec names its new system cases, and its first job adds them to this plan and to test/systest, tests-first. A tools- or docs-only batch says "no gameplay change; regression only"."
- L224: "After each batch: the full check's play-test count (test/systest) is quoted by verify. The emulator gameplay run is added once emu1 makes it work on this PC. Until then, the gate records "emulator run blocked: smoke tool crash"."
- L232: `| Every batch (verify) | Play-test count (test/systest) from the full check, quoted by verify | inside the full check | verify | none |`
- L233: `| Every batch (emulator) | Emulator gameplay run: blocked until emu1 (gate records "emulator run blocked: smoke tool crash") | not yet measured | agent, after emu1 | none yet |`
- L12 (unchanged): `| Last full system run | None yet. ...`

## Checks

- Grep: all four new lines found once each; "None yet" still at line 12.
- tools/mine.sh: RESULT ok, 0 files formatted, 0 packages analyzed, 0 packages tested (docs-only change, so no Dart step ran).
- Tests-first: exempt, docs only.

## Self-check (review-rules part A)

1. Host setups: not applicable (docs only).
2. Kept state: not applicable.
3. Combination with other states: not applicable.
4. Stayed inside allow: (docs/test/system-test-plan.md and this report).
5. Stops: none needed.
6. Looks: not applicable (docs only).

## Questions

1. The brief's "directly after the sentence" was read as "after the paragraph that holds it" (see Decisions). Confirm that is what was wanted.
2. Row text "(gate records "emulator run blocked: smoke tool crash")" appears in both the paragraph and the table row, as the brief specifies. Check whether the gate wording should be a shared name.

## Suggestions

- None beyond the questions above.

## Commit message — a draft

Document the per-batch system test rule in the test plan

Section 6 now says the new system cases of each batch are added to the plan
and to test/systest before the batch starts (tests-first), and that the
full check's play-test count is quoted after each batch. Two table rows
record the verify step and the emulator run, which stays blocked until
emu1 works on this PC. Docs only; no gameplay change.

## Status row

p2 done: section 6 per-batch rule and two cadence rows added to the system test plan; section 0 still "None yet". Open: emulator gameplay run blocked until emu1 works on this PC.

## Delete

- none
