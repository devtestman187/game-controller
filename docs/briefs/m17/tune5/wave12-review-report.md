## Summary

Verdict: needs Claude.
Counts: must 2, should 7, could 2.
1. must: REPORT.md:230 says keeping the baseline changes nothing, but the baseline's save rule is not the app's rule (variants.dart:72 vs sim_rules.dart:96), so the first two options are misstated.
2. must: REPORT.md:160 lists `stopApp` as closed at "Now 6" parameters; stop_app.dart:15-21 still takes six (state and five named), over the limit of five.
3. should: REPORT.md:186 says `lastPlaces` is never read; night_sim.dart:286 reads it, so the backlog item is false.

## Findings

- **must** docs/briefs/m17/tune5/REPORT.md:230 Option 1 "Keep the baseline (B). Changes nothing." is wrong: B is last-place-only saving (variants.dart:72, `SaveRule.lastOnly`), while the app's rule is everyone (sim_rules.dart:96; stop_app.dart:78), so B is not today's app and option 2 would not change the app as written → state B's save rule and the app's rule in the Legend (line 9) and restate options 1 and 2 against the app.
- **must** docs/briefs/m17/tune5/REPORT.md:160 `stopApp` is listed under "how each closed" at "Now 6", but tools/sim/stop_app.dart:15-21 still takes six parameters (state plus five named), over the guideline limit of five → mark it open and bundle the five named inputs into a value object.
- **should** docs/briefs/m17/tune5/REPORT.md:163 The other must findings are "closed by f1 and f3, per the job's facts" with no fixed marker, and the wave11 must on `roadworks_places_test` (REPORT.md:171) has no closure line at all → give each must its status and the evidence, or list it as open.
- **should** docs/briefs/m17/tune5/REPORT.md:186 "The `lastPlaces` field is never read" is false (tools/sim/night_sim.dart:286 passes `places: lastPlaces`); "night_sim.dart:447-458" is outside the 362-line file; and "stop_app.dart:29-42 offers Roadworks only to the last seat" is false (stop_app.dart:33-41 uses each seat's place) → delete the claim; the last-seat-only offer is night_sim.dart:298-302 (the v3 path).
- **should** docs/briefs/m17/tune5/REPORT.md:148 "No early 'End night' by the host (`party_night.dart:111`)" cites the early end itself: line 111 is `endNow` (party_night.dart:106-111, "Ends the night on the round just played"), so the sim omits a real app path → state that the app has an early end and the sim does not model it, and make it an owner decision.
- **should** docs/briefs/m17/tune5/REPORT.md:233 Options 4 and 5 say only "as defined in the variant file", so they do not state what each would change, which the brief requires → name the rule change for V4 and V5 from the variant file, or mark it open.
- **should** docs/briefs/m17/tune5/REPORT.md:161 The 120-column must is moved to the backlog without a decision entry, and its count differs: "about 50 lines in 17 files" (line 161) vs "46 lines" in `tools/sim` (line 185) → record the owner decision and use one count with its scope.
- **should** docs/briefs/m17/tune5/REPORT.md:170 The musts and backlog lines carry job ids (f1, f2, f3) and file names (wave10-review-report.md, wave11-review-report.md), which the brief excludes for these lines → remove the ids and log file names from those lines.
- **should** docs/briefs/m17/tune5/r1-report.md:1 The report has no Summary block in its first 40 lines, which docs/briefs/m17/tune5/run-findings.md:5 records for r1 → add a Summary block at the top.
- **could** docs/briefs/m17/tune5/r1-report.md:22 "tools/mine.sh: see the Checks line in the final answer" records no pass or fail → write the mine.sh result into the report.
- **could** docs/briefs/m17/tune5/REPORT.md:88 The section D header "the share of nights each mix won" is the job's own reading of the column names, not in the numbers file (r1-report.md Q7) → confirm the meaning or drop it.

## Decisions to confirm

- docs/briefs/m17/tune5/REPORT.md:146 The team-round chance 0.2 is copied as an assumption; it drives every team-round number, and its source was not checked.
- docs/briefs/m17/tune5/REPORT.md:148 Early "End night" is left out of the sim; the owner should confirm that is intended, since the app has it.
- docs/briefs/m17/tune5/REPORT.md:161 The 120-column must was moved to the backlog; that changes its severity and needs the owner's word.
- docs/briefs/m17/tune5/REPORT.md:163 The must closures rest on "the job's facts", not on the REVIEW.md markers.
- docs/briefs/m17/tune5/REPORT.md:88 The meaning of the win columns in section D is a reading, not a documented column.

## Could not check

- not read: docs/briefs/m17/tune5/r1-facts.md (section order, the Disclosures and Refusals sections) and r1-numbers.md in full; only the lines matched by the greps were compared (REPORT.md:20, 39, 66, 68, 75, 107 matched r1-numbers.md; no other numbers were compared).
- not read: docs/briefs/m17/tune5/REVIEW.md (lines 15-48), so the must markers were not checked.
- not read: docs/briefs/m17/tune5/wave11-review-report.md and wave10-review-report.md beyond line 20.
- not read: docs/briefs/m17/tune5/REFUSALS.md.
- not read: variants.dart rule text for V0, V3, V4 and V5 (only the save rule lines 55 and 72 were seen).
- Not checked: "12 of 12" and "96 of 96" compared rows (REPORT.md:151); the sim CSV has 210 rows with V1 or V2 prefixes, and no headline view was checked against it.
- Not opened: docs/review-rules.md part B and docs/coding-guidelines.md in full; the standing extract was used for the rules.
- Not run: tools/mine.sh (read-only job).
- Not checked: the 30 s default claim (REPORT.md:149).

## Commit message — a draft

Tune 5 r1 review: findings on REPORT.md and the r1 report

Review of the wave12 job (tune 5 r1: REPORT.md and r1-report.md), read-only. Adds
docs/briefs/m17/tune5/wave12-review-report.md with the findings. Two must findings:
the baseline's save rule is misstated against the app in options 1 and 2, and
stopApp is listed as closed at six parameters, over the limit of five. No code or
other document changed.

## Status row

Done: wave12 (tune 5 r1) reviewed: 11 findings (2 must, 7 should, 2 could) in the review report. Open: the must findings (baseline save rule in options 1-2; stopApp at six parameters), the r1 Summary block and mine.sh result, and the owner's choices in Decisions to confirm.

## Delete

- none
