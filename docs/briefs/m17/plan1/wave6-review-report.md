## Summary

Verdict: small fixes. Counts: must 0, should 1, could 1.

- The three cites are true: `night_adapter.dart:89-93` is `cityNightFor` (file is 94 lines); `night_director.dart:118-119` holds `levelChanged` and `steady`; `local_shop_panel_test.dart:351` is the landscape `testWidgets`.
- The C18 test cite appears twice in one row (Must see and Automated?).
- The f4 report's self-check does not answer review-rules part A1 to A6.

## Findings

- **should** docs/briefs/m17/plan1/f4-report.md:21 The Self-check section has three bullets and none answers review-rules A1 to A6 (host setups, kept state, combinations, folder, stop, every look) → add one line per A1 to A6 to the report; "not affected" is an answer.
- **could** docs/test/system-test-plan.md:142 The C18 row cites `local_shop_panel_test.dart:351` in both Must see and Automated?, so the one cite is repeated → keep it in Automated? only, unless Claude wants it in Must see.

## Decisions to confirm

- C18 cite in Must see as well as Automated? (f4 question 1): the brief said "add it to the row" without naming a column; the job put it in both. Why: a tester reads Must see, so the cite there duplicates the Automated? column.
- C18 Automated? text uses `local_shop_panel_test.dart:351` without the `packages/party_host/test/` prefix (f4 question 2): the job kept the brief's wording as given. Why: the other rows use the full path, so the cell is inconsistent.

## Could not check

- `tools/mine.sh` result claimed in docs/briefs/m17/plan1/f4-report.md (Checks): not run by me; it is a read-only review.
- The other 16 rows of section 2c (the job's report says they were not re-checked; the brief did not ask for them).
- docs/briefs/m17/plan1/run-findings.md: its two entries are about f1 and f3, not f4; no f4 entry, so nothing to count.
- Tests: none; the wave is docs only, so the test rule does not apply.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
docs: add review of the wave 6 (f4) job

Read-only review of the f4 job (section 2c cites C1, C9 and C18).
Checked the three cites against the code: all true. Findings: the
f4 report's self-check does not answer review-rules A1 to A6, and
C18 repeats its test cite in two columns. No file changed but the
report.
```

## Status row

- wave 6 (f4) review: section 2c cites C1, C9 and C18 verified true; open: f4 self-check lacks review-rules A1 to A6 (should), C18 cite repeated in Must see (could).

## Delete

- none
