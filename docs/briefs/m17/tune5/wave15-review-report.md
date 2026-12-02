## Summary

Verdict: small fixes.
Counts: must 1, should 2, could 0.
1. The r4 report has no A1–A6 self-check lines, which the r4 brief (item 5) and review-rules part A require.
2. REPORT.md:188 says the stopApp body is 72 lines, but the range it now cites (15-88) is 74 lines; the 72 came from the old 13-84 range.
3. REPORT.md:161 and :185 use 56 lines in 18 files, not the 34 lines in 14 files the r4 brief gave; the worker flagged this as a question.

## Findings

- **must** docs/briefs/m17/tune5/r4-report.md:1 The report has no A1–A6 self-check lines (grep for `A1`…`A6` and "host setup" finds nothing; the report goes Summary, edited lines, checks, questions) → add the six one-line answers the brief lists ("A1 host setups: not affected" … "A6 looks: not affected"; A4 names docs/briefs/m17/tune5).
- **should** docs/briefs/m17/tune5/REPORT.md:188 "the `stopApp` body is 72 lines" no longer matches the cited range `stop_app.dart:15-88`, which is 74 lines (the body after the signature, lines 23-88, is 66) → state the line count for the cited range, after the owner or Claude confirms that a number change is allowed (the r4 brief said change no number).
- **should** docs/briefs/m17/tune5/REPORT.md:161 and :185 "gives 56 lines in 18 files" replaces the wording the r4 brief set ("34 lines in 14 files"); my own count (Grep `.{121,}` over `tools/sim/*.dart`) gives 56 occurrences in 18 files, so the worker's figure is correct for that method → Claude to choose which figure stands, and if 34/14 is kept, name the method that produces it.

## Decisions to confirm

- The 120-column figure: the worker used its measured 56/18 in both places instead of the brief's 34/14. The measured figure reproduces; the brief's does not, on the method I used. Why it matters: the number goes into the backlog and the commit draft.
- The Roadworks and "other must" closures say "fixed in the fix round" and the committed REVIEW.md "predates" it. The code agrees on Roadworks: `tools/sim/stop_app.dart:37-44` offers Roadworks by each player's place. REVIEW.md itself was not read.

## Could not check

- not read: docs/coding-guidelines.md (the brief lists it; the job is docs-only, so I checked the docs against the code and the review rules instead).
- REVIEW.md (the claim that it predates the fixes): not read.
- `tools/sim/variants.dart:8` and `:23-25` (the citations in REPORT.md:9 and the unchanged "B" line): not checked line by line; only the file's header and `variantRules` were read.
- No test or code changed in this diff, so no test check was possible or needed.
- run-findings.md has no entry about this job or its wave (grep for "wave15" and "r4" found none).
