## Summary

small fixes: must 0, should 3, could 1 (review of r2, commit a0c01973, 2 files: REPORT.md and r2-report.md)
1. REPORT.md:186 says the Roadworks item is "Closed by a fix in this batch"; no fix is in r2, and REPORT.md:162 says "closed by fix job f2".
2. REPORT.md:9 cites variants.dart:8 for "Save for everyone"; that line says only "the app as it is" (the rule is sim_rules.dart:96).
3. docs/briefs/m17/tune5/r2-report.md has no part A self-check (A1 to A6) answers.

## Findings

- **should** docs/briefs/m17/tune5/REPORT.md:186 The Roadworks backlog item says "Closed by a fix in this batch", but no fix is in r2's allow list, the Musts line at REPORT.md:162 says "closed by fix job f2", and r2's own status row says the closure is still open → reword to "open until a fix job lands", or drop the closure sentence and leave the item in the backlog.
- **should** docs/briefs/m17/tune5/REPORT.md:9 The Legend says V0 is "Save for everyone" and cites variants.dart:8, but variants.dart:8 only reads "V0: the app as it is."; the rule itself is SaveRule.everyone at sim_rules.dart:96 → add sim_rules.dart:96 to the citation (keep variants.dart:8 for "the app as it is").
- **should** docs/briefs/m17/tune5/r2-report.md:1 The report has no answers to the review-rules part A self-check (A1 host setups, A2 kept state, A3 state combinations, A4 folder, A5 stop, A6 looks), which review-rules.md and coding-guidelines §11 require in every job's report; for a docs-only job the answers can be "not affected" → add the six one-line answers as a section before the commit message draft.
- **could** docs/briefs/m17/tune5/REPORT.md:188 Outside this job's diff (pre-existing): "`stop_app.dart:13-84`: the `stopApp` body is 72 lines" and "save switch at lines 72-78" do not match the file: stopApp runs stop_app.dart:15-88 and the save switch is at lines 75-82 → correct the ranges the next time this block is edited.

Checked and true (no finding): the Option 1 and Option 2 text matches variants.dart:23-24 and SaveRule.lastOnly (variants.dart:72, stop_app.dart:79); the stopApp "6 parameters (state plus five named, stop_app.dart:15-21)" matches the signature; Roadworks "per place" matches roadworksOffered (rules.dart:219-224, `place == lowestPlace`) at stop_app.dart:39-41 and night_sim.dart:286; the v3 last-seat path at night_sim.dart:298-302 matches; the edited line numbers 9, 160, 186-187, 231-232 match the file; no number changed; grep of REPORT.md for best, recommend, should, better, worse has no hits (re-run here); only the two allowed files changed.

## Decisions to confirm

- The Roadworks backlog wording "Closed by a fix in this batch" was kept because the brief gave it verbatim; it is the claim in finding 1 → owner or Claude to decide the wording before the status row is trusted.
- Option 1 keeps "the tie-wording gap is in section B" (r2-report.md Questions 2) → this is a pointer in an options line, not a number; confirm it stays, or the options carry numbers only.

## Could not check

- The `tools/mine.sh` run that r2-report.md reports as "RESULT: ok" was not re-run here; the claim is unverified by me.
- Whether a Roadworks fix job exists or is queued: not in any file I could read.
- The numbers in REPORT.md sections A to D (the V0 and B rows cited by the options) were not re-derived from the CSV.
- run-findings.md has no entry for r2 (its entries are wave1-t0b, t1a, f1, f2 and r1), so there is no "passes on the old code" item for this job.
- Two untracked files in git status (docs/briefs/m17/tune5/sim-results-v5.csv, sim-tables-v5.md) are not in r2's commit and were not reviewed.
