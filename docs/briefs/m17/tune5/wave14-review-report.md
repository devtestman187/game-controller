# wave14 review: tune5 r3 (wording fixes in REPORT.md, docs only)

## Summary

- Verdict: small fixes
- Counts: must 0, should 2, could 0
- Most important:
  1. REPORT.md:163 says the closures are recorded in REVIEW.md; REVIEW.md has no per-item closures and still lists Roadworks per place as open.
  2. REPORT.md:161 says 46 lines over 120 columns in tools/sim; the same count finds 39 lines in 15 files.
  3. Only two findings; the r3 report's wave-label mapping is listed under Decisions.

## Findings

- **should** docs/briefs/m17/tune5/REPORT.md:163 The closure wording "closed by the fixes in this batch; REVIEW.md carries the verdicts" is not backed by REVIEW.md: it has no per-item verdicts (only the summary at REVIEW.md:97, which lists 8 open musts including Roadworks per place and the parameter counts), and REVIEW.md:80 says STATUS.md and REVIEW-VERDICTS.md do not exist → write the closure as unverified, or cite the fix record that shows each closure, and do not point to REVIEW.md for it.
- **should** docs/briefs/m17/tune5/REPORT.md:161 The count "46 lines over 120 columns in tools/sim" does not reproduce: a search for lines with 121 or more visible characters (no CR) under tools/sim gives 39 lines in 15 files → recount with a stated method and use the same figure in every place, or state the method (for example, count with `.` including CR, which gives 61) and fix the number.

## Decisions to confirm

- REPORT.md:164 and :170: the wave labels were mapped to the night_sim split review and the fix-round review by reading the review contents (r3-report Decisions, line 29); confirm the mapping, since REPORT.md now uses the labels in place of the file names.
- REPORT.md:221: the r3 job edited a line outside its named ranges (the "f3 used 50 turns" line) to remove a job id; the brief's own grep step allowed it, so this is a note, not a defect.

## Could not check

- docs/coding-guidelines.md and docs/review-rules.md: not read in full; the change is docs only, so the rules were judged from the worker extract.
- The fixes that the "closed" lines (REPORT.md:162, :163) refer to are not in the reviewed range (aed9fed0..a7e9926c, which contains only the r3 docs commit); their closure was not checked.
- REPORT.md:195 ("rests on one 24 ms sample"), which the r3 report asks to be judged, was not checked.
- The endNow citation (REPORT.md:148, party_night.dart:106-111) was checked: the doc comment starts at 106, the method at 111 and its body runs to 117; the citation is accurate as a start-to-signature range.
