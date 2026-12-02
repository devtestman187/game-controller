## Summary

- REPORT.md Legend now says V0 is the app as it is and B is V0 with only the save rule changed to last place.
- REPORT.md Options 1 and 2 now name V0 (keep the app) and B (save bonus for last place only), with their rows.
- REPORT.md Musts stopApp line, and the tools backlog Roadworks item, corrected; a stopApp parameter backlog line added.

## Files changed

- `docs/briefs/m17/tune5/REPORT.md`:
  - line 9 (Legend, Variants): V0 and B defined from `variants.dart:8` and `variants.dart:23-25`.
  - line 160 (Musts, stopApp): now "Still open: 6 parameters (state plus five named, stop_app.dart:15-21), over the limit of 5".
  - lines 186-187 (Tools backlog): the Roadworks item replaced with the per-place text; one new backlog line for the stopApp parameter count (the backlog had none). The file grew by one line here.
  - lines 231-232 (Options 1 and 2; 230-231 before the backlog insert): option 1 = V0, option 2 = B. Options 3-5 and "None is singled out." unchanged.
- `docs/briefs/m17/tune5/r2-report.md`: this report (new).

No number was changed. The grep for best, recommend, should, better, worse on REPORT.md returned no hits.

## Checks

- `tools/mine.sh` (run once after the last edit): `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. Docs only, so no code was checked.
- grep of REPORT.md for best, recommend, should, better, worse: no hits.

## Questions

1. The backlog text says the Roadworks item is "Closed by a fix in this batch". No fix is in this job's allow list; the text is as the brief specified. Confirm that a fix job really closes it, or reword to "open".
2. Option 1 keeps "the tie-wording gap is in section B" because that gap is in the V0 rows. Remove it if the owner wants options to carry numbers only.

## Suggestions

- The Musts line 163 and the Tools backlog contain other stale statements (for example line 186's old "Listed as a must" was removed here; the wave lines are untouched). Not in this brief.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

tune5 r2: fix three wrong statements in REPORT.md

Legend: V0 is the app as it is; B is V0 with only the save rule
changed to last place. Options 1 and 2 now name V0 and B with their
rows. The stopApp musts line and the Roadworks backlog item now match
stop_app.dart and night_sim.dart. Docs only; no number changed.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 r2: REPORT.md legend, options 1-2, stopApp musts line and Roadworks backlog corrected (done); the "closed by a fix in this batch" claim still needs a fix job to be true (open).

## Delete

- none
