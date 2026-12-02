# r1 report: REPORT.md written

File written: docs/briefs/m17/tune5/REPORT.md (new; text only).
Sections, in order: Legend; Shown first (A, B, C, D); How the numbers were made; Assumptions; What changed in this batch; Musts from the run reviews and how each closed; Tools backlog; Disclosures; Refusals; Options for the owner.
Word count of REPORT.md: 2982 (wc -w).

## Files changed

- docs/briefs/m17/tune5/REPORT.md: new study report. Numbers copied from r1-numbers.md (sections A, B, C, D as code blocks, unchanged). Legend at the top. Options list at the end, first line says no rule or price changed, none singled out.
- docs/briefs/m17/tune5/r1-report.md: this report.

## Self-check of the wording rules

- grep of REPORT.md for best, recommend, should, could, better, worse, wins, loses, prefer, and bold markers: after fixes, 0 hits. Review labels in the musts and backlog lists were renamed "flagged", "non-must" and "minor" for this reason.
- Word-count run: wc -w gives 2982 after the last edit.

## Checks run

- Read: r1.md, COMMON.md, r1-facts.md, r1-numbers.md, REVIEW.md lines 15-48, wave10-review-report.md lines 1-20, wave11-review-report.md lines 1-20.
- Grep (forbidden words and bold markers): 1 hit, fixed; re-grep: 0 hits.
- wc -w: 2982 words.
- tools/mine.sh: see the Checks line in the final answer.

## Questions

1. Musts closure: the must lines in REVIEW.md (lines 17-24) carry no "fixed" marker in the read range. The brief says "marked fixed". I wrote the closure from the job's facts ("closed by f1 and f3") and said so in REPORT.md. Is there a marker elsewhere?
2. wave10 and wave11 downgrade reasons: the brief asks for each unfixed finding with its reason. Lines 1-20 of both files give findings but no reasons and no fixed status. I listed them as findings in REPORT.md and did not say which were downgraded. Should I read further in those files (beyond the brief's range) to get the reasons?
3. wave11 counts: the Summary says 8 should and 5 could; lines 1-20 show 6 non-must lines and no minor ones. Which lines hold the rest?
4. Options for the owner: the facts and numbers say what V0, V3 and V4/V5 are by name only (V4 and V5 = the two 5-8 player variants). The exact rule each changes is not in the read range, so the options say "as defined in the variant file". Should the owner's options name the rule changes exactly? That needs the variant file, which was not in the read list.
5. Team-round assumption: the facts say the chance 0.2 is a named assumption; I copied it as given without checking the source.
6. Column meanings: the report gives CSV column names only, with no plain-language meanings, because the facts do not define them.
7. Section D's "win_build/win_save/win_mixed" labels: the numbers file gives the column names; I wrote "the share of nights each mix won" in the header of section D. That phrase is my reading of the column name; please confirm.
8. The report's three-line header in this file is in addition to the full report below, because the brief asks for three lines and the job asks for a full report.

## Suggestions

- Add the variant file path to the legend so a reader can check each variant's rule.
- Keep the REVIEW.md must lines with a fixed marker when closed, so later reports can cite them directly.

## Commit message — a draft

Tune 5 r1: write REPORT.md from the numbers file

Adds docs/briefs/m17/tune5/REPORT.md, the study report for tune 5. Numbers
are copied from r1-numbers.md (seed 17, 5000 nights, 540 rows) without
recomputing. Sections A-D are the headline views; the report lists the
musts, the tools backlog, the disclosures and five options for the owner.
No rule or price changed; the options are not marked as preferred.

## Status row

Done: REPORT.md written (numbers, assumptions, musts, backlog, disclosures, options; 2982 words, no banned words). Open: the owner's choice among the five options; must-closure markers in REVIEW.md; wave10/wave11 downgrade reasons (beyond lines 1-20).

## Delete

- none
