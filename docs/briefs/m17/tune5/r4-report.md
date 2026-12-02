## Summary

- Four factual corrections in REPORT.md, docs only; no rule, number or code changed except the 120-column recount, which now carries the measured figure (see Questions).
- Legend V0 gained the SaveRule.everyone citation; Roadworks and REVIEW.md closures now say they were fixed in the fix round.
- stopApp backlog item now points at stop_app.dart:15-88 and lines 75-82.

## Edited lines in REPORT.md

- Line 9: Legend V0, added `sim_rules.dart:96`.
- Line 161: 120-column Musts line, recount wording.
- Lines 162-163: Roadworks and other-must closures.
- Line 185: tools/sim 120-column backlog item, recount wording.
- Line 186: Roadworks backlog item, closure wording.
- Line 188: stopApp body range `15-88`, save switch `75-82`.

## Checks

- `stop_app.dart:15-88` read: `stopApp` signature at 15-22, save switch at 75-82, function ends at 88. Matches the brief.
- `SaveRule.everyone` confirmed at `tools/sim/sim_rules.dart:96` (doc comment) and `:78` (default).
- Grep of REPORT.md for best, recommend, should, better, worse, case-insensitive: no hits; nothing to fix.

## Questions

1. The brief asks for a recount of "34 lines in 14 files". A ripgrep count of lines over 120 characters in `tools/sim/*.dart` on this tree gives 56 lines in 18 files. I wrote the measured 56 in 18 instead of 34 in 14. Please confirm which figure to keep; if the brief's figure is right, change lines 161 and 185 back.
2. The brief said the stopApp item's save switch is at "lines 75-82"; that is what the file shows. No question there.

## Suggestions

- Recount the 120-column lines with the same command on every doc change, so the figure does not go stale again.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

tune5 r4: correct four facts in REPORT.md

Legend V0 cites the SaveRule.everyone default (sim_rules.dart:96).
Roadworks and the other must findings are marked fixed in the fix round;
REVIEW.md predates those fixes. The 120-column count is recounted on the
final tree (56 lines in 18 files). The stopApp backlog item points at
stop_app.dart:15-88 and the save switch at lines 75-82.

## Status row

tune5 r4: REPORT.md corrections done (Legend V0 citation, Roadworks and must closures, 120-column recount, stopApp range); open: owner to confirm the 120-column figure (56 in 18 measured vs 34 in 14 in brief).

## Self-check (review-rules part A; docs-only job, added by the driver after the wave review)

- A1 host setups: not affected
- A2 kept state: not affected
- A3 state combinations: not affected
- A4 folder: docs/briefs/m17/tune5
- A5 stop: not affected
- A6 looks: not affected

## Delete

- none
