## Summary

- Two figures in `docs/briefs/m17/tune5/REPORT.md` now match the tree: the 120-column recount and the `stopApp` length.
- Docs only: no code, no program run; `tools/mine.sh` reports ok with nothing to format or analyze.
- Open: the 120-column rewrap and the `stopApp` splits stay in the tools backlog; the severity still needs the owner's word.

## Lines edited in REPORT.md

- Line 161 (Musts, 120-column item): the recount text replaced; "46 lines ... at the part 10 review" kept.
- Line 185 (Tools backlog, 120-column item): the same recount text replaced; "rewrap by hand" kept.
- Line 188 (Tools backlog, `stop_app.dart:15-88`): "the `stopApp` body is 72 lines" replaced by the function-length text (74 lines, signature line 15 to last line 88); the rest kept.

## Computed values

- Recount: `grep -cE '.{121,}' tools/sim/*.dart` over 30 files gives 34 lines in 14 files. Per file: bots 2, night_sim 2, night_sim_test 5, roadworks_places_test 1, run_sim_v3 1, run_sim_v5 5, sim_cell 1, sim_report 5, sim_stats 1, stop_app 3, stop_app_test 3, strategies 1, strategies_test 3, variants_test 1. Sum 34. Files with 0 lines are not listed.
- `stopApp`: signature at `stop_app.dart:15` (`int stopApp(`), closing `}` at line 88; 88 - 15 + 1 = 74 lines.
- Tree check: `git diff --stat a5ed6f4a HEAD -- tools/sim` is empty, so the counts hold at HEAD (43051887).

## Answers

- A1 host setups: not affected
- A2 kept state: not affected
- A3 state combinations: not affected
- A4 folder: docs/briefs/m17/tune5
- A5 stop: not affected
- A6 looks: not affected

## Checks

- `tools/mine.sh`: RESULT ok (0 files formatted, 0 packages analyzed, 0 packages tested). Run once after the edits; no fix needed.
- Grep of REPORT.md for best, recommend, should, better, worse (case-insensitive): no matches.

## Questions

1. The old figure was 56 lines in 18 files; the recount now gives 34 lines in 14 files, a drop of 22 with no code change in `tools/sim` since a5ed6f4a. The old count's method is not recorded, so I could not say why it differed. Please confirm the new method is the one wanted.
2. The brief names commit a5ed6f4a as the final tree; HEAD is 43051887, one commit later. `tools/sim` is unchanged between them, so I wrote the figure against HEAD and cited a5ed6f4a as the brief asked.
3. The 46-line figure at the part 10 review is kept as written; it is not reproducible from the current tree, and the report does not say which tree it came from.

## Commit message — a draft

tune5 r5: correct the 120-column count and stopApp length in REPORT

Recount of lines over 120 columns in tools/sim/*.dart (grep -E '.{121,}', 30 files)
gives 34 lines in 14 files, replacing the old 56 lines in 18 files. stopApp spans
lines 15-88, which is 74 lines, replacing the old 72. Docs only; the part 10 figure
of 46 is kept as recorded. The 120-column rewrap and the stopApp splits stay open
in the tools backlog.

## Status row

tune5 r5: REPORT.md 120-column recount (34 lines in 14 files) and stopApp length (74 lines, 15-88) corrected; open: the 120-column rewrap, the stopApp parameter and body splits, and the owner's word on the severity.

## Delete

- none
