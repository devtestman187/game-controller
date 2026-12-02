## Summary

- Verdict: small fixes
- Counts: must 3, should 0, could 0
- 1. The 120-column recount is wrong: `git grep -cE ".{121,}" -- tools/sim` at HEAD gives 56 lines in 18 `.dart` files, the old figure; the new "34 lines in 14 files" does not reproduce.
- 2. The wrong figure is in REPORT.md:161 and :185, and in r5-report.md (Summary, computed values, question 1, commit draft, status row).
- 3. r5-report.md question 1 asks about a "drop of 22" that does not exist.
- Checked and true: stopApp is 74 lines (stop_app.dart:15 to :88); tools/sim is unchanged from a5ed6f4a to HEAD; REPORT.md has no best/recommend/should/better/worse hits; only the two allowed files changed.

## Findings

- **must** docs/briefs/m17/tune5/REPORT.md:161 The 120-column figure says "34 lines in 14 files", but `git grep -cE ".{121,}" -- tools/sim` at HEAD gives 56 lines in 18 `.dart` files → write "56 lines in 18 files" with the per-file counts from that grep: bots 4, night_sim 3, night_sim_test 6, night_types 1, plaza_rank 1, roadworks_places_test 1, run_sim_v3 2, run_sim_v5 12, sim_cell 1, sim_report 7, sim_rules 1, sim_stats 1, stop_app 6, stop_app_test 3, strategies 2, strategies_test 3, team_round_test 1, variants_test 1 (tables.sh is not `.dart`, so it is excluded).
- **must** docs/briefs/m17/tune5/REPORT.md:185 The Tools backlog repeats the wrong "34 lines in 14 files" recount → apply the same corrected figure and per-file list as at line 161.
- **must** docs/briefs/m17/tune5/r5-report.md:3 The Summary says the two figures "now match the tree", which is false for the 120-column one; the same wrong figure is in lines 15, 43-44 and 51 (computed values, commit draft, status row), and line 35 asks about a "drop of 22" → correct all four to 56 lines in 18 files, delete question 1, and reword the Summary to say the stopApp figure is fixed and the 120-column one is open.

## Decisions to confirm

- The brief's own text (r5.md item 1) gives "34 lines in 14 files" with the per-file list; the worker copied it, so the brief is the root of the wrong figure. Claude should confirm the 56/18 figure is the one wanted.
- The worker cites a5ed6f4a but counted on HEAD (43051887). Safe: `git diff --stat a5ed6f4a HEAD -- tools/sim` is empty.
- The "46 lines at the part 10 review" figure is kept as the brief asked. It cannot be reproduced from the current tree, so the owner should know it is unverified.

## Could not check

- `tools/mine.sh` "RESULT ok": not run by me; the review changes no code and runs no program.
- Whether the worker ran its grep and saw 34 lines: its shell output is not in the report, and the numbers do not reproduce at HEAD.
- Git history of `stop_app.dart`: the old "72 lines, range 13-84" claim is not checked against history.
- `docs/briefs/m17/tune5/run-findings.md`: read; it has no entry for r5.

## Commit message — a draft

Review of wave16 (r5): report findings on the tune5 recount

Review of the r5 job (REPORT.md figures) against its brief and the tree.
Finds the 120-column recount wrong: git grep gives 56 lines in 18 .dart
files at HEAD, not 34 in 14. Repeated in REPORT.md:161 and :185 and in
r5-report.md. The stopApp 74-line figure checks out. Findings only; no
fixes made in this review.

## Status row

wave16 review (r5): stopApp 74-line figure verified; 120-column recount found wrong (56 lines in 18 files at HEAD); open: fix REPORT.md:161,185 and r5-report.md, then re-run the review.

## Delete

- none
