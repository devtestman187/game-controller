## Summary

- Job r6 (docs only): the Disclosures section of REPORT.md now has the t2b wording fix, the commit and history notes, the r4 edit note and the brokeStops note; a new Downgraded section lists three items.
- Lines edited: REPORT.md only. The t2b line in Disclosures was replaced by the brief's wording; four Disclosures lines follow it; a `## Downgraded` section with a heading and three lines sits before `## Refusals`.
- No number elsewhere changed. No program was run. `tools/mine.sh` printed `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (nothing to format or test). A grep of REPORT.md for best, recommend, should, better, worse found no hits.

## Self-check (review-rules part A)

- A1 host setups: not affected (docs only).
- A2 kept state: not affected (docs only).
- A3 state combinations: not affected (docs only).
- A4 folder: docs/briefs/m17/tune5
- A5 stop: not affected (no code changed).
- A6 looks: not affected (no UI).

## Checks run

- `tools/mine.sh`, run once after the edits: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`.
- Grep of REPORT.md for `best|recommend|should|better|worse` (case-insensitive): no matches.
- Facts checked with read-only git and grep: commit 1f4376c7 message says the `stop_app.dart` wiring is not in the change, and the commit touches `stop_app.dart`; commit 363d32e7 touches `stop_app.dart` by 8 lines (`8 +-`); "Update (f3)" is the first line of t2a-report.md and t2b-report.md.

## Decisions

- Disclosure (a) and (c) name commit ids and `run.log` because the brief asks for them in the text; the stop line bans new ids and log names in general (see Questions).
- The f4 sentence in disclosure (d) is the fact from f4-report.md line 23 (300 seeds, price 100, every player broke at every stop, `brokeShapeOk` refuses them). I left out "the new check holds on the real run", which this job did not run.

## Questions

1. The stop line says "no names, ids, costs or log file names", and disclosures (a) and (c) as written name commit ids, `Fable` and `run.log`. I kept them because the do-list gives them word for word. Say if they should go.
2. Downgraded, third line: the brief's phrase "the case is covered by the changed test" is not in REPORT.md or t0b-report.md, so I used the fact from `t0b-report.md:7` (plain run 14 of 14 cases) instead.
3. The brief asks this report to end with the three closing sections, and COMMON.md asks for a `## Hand-over` at the end. I put `## Hand-over` just before the three closing sections.

## Hand-over

- REPORT.md: Disclosures (t2b line replaced, four lines added), new `## Downgraded` section. No other change.
- Open for the owner: the 6-parameter `stopApp` and the t0b red run stay in the tools backlog, as the Downgraded section says.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs tune5 r6: disclosures and downgrades in REPORT.md

Rewrite the t2b disclosure to say the gate was designed by main and
applied by the driver as a hand fix. Add disclosures for the commit
messages of 1f4376c7 and 363d32e7, the r4-report.md in-place edit,
and the all-broke simulator path that f4 tested. Add a Downgraded
section for the stopApp parameter limit, the t2a/t2b Blocked texts
kept with Update (f3) notes, and the t0b red run.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 r6: REPORT.md disclosures and the Downgraded section are written (docs only); open: the 6-parameter stopApp and the t0b red run on the old file stay in the tools backlog.

## Delete

- none
