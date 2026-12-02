# tune5 r3 report: wording fixes in REPORT.md (docs only)

## Summary

- Changed only `docs/briefs/m17/tune5/REPORT.md`: wording of the End night assumption, options 4 and 5, the Musts section and one line of the sim-changes list.
- No number, rule, price or code changed; no program was run.
- Job ids and review file names removed from the Musts section; the two open must lines now say "Open: not closed in this batch."

## Changes (REPORT.md, line numbers after the edit)

- Line 148: the End night assumption now states that the app lets the host end a night early (`endNow`, party_night.dart:106-111), that the sim does not model it, and that whether to model it is the owner's decision.
- Line 156: removed the job id "(f1)" from the `night_sim.dart` split line.
- Line 161: the 120-column line now says 46 lines over 120 columns in tools/sim (the backlog count), and that the severity moved from must to the backlog and needs the owner's word. The old "about 50 lines in 17 files" was the only occurrence of that count.
- Line 162: "closed by fix job f2" became "closed by a fix in this batch".
- Line 163: "closed by f1 and f3 ... the closure rests on the job's facts" became "closed by the fixes in this batch; REVIEW.md carries the verdicts".
- Line 164: the wave10 review header now reads "The review of the night_sim split (Summary and findings, lines 1-20)"; the file name is gone.
- Line 165: "the f1 report" became "the night_sim split report"; the must line ends "Open: not closed in this batch."
- Line 168: "the f1 report" became "the night_sim split report".
- Line 170: the wave11 header now reads "The review of the fix round (Summary and findings, lines 1-20)"; the file name is gone.
- Line 171: the roadworks_places_test must line ends "Open: not closed in this batch."
- Line 174: "the f3 red step" became "the red step of a fix in this batch".
- Line 178: "The wave10 and wave11 findings" became "The findings"; "wave11" became "the fix-round review".
- Line 221: "f3 used 50 turns" became "A fix in this batch used 50 turns" (found by the grep for job ids; it was outside the named lines).
- Lines 234 and 235 (Options 4 and 5): "as defined in the variant file" replaced by the actual change: V4 one more road tile at 5-8 players (variants.dart:17); V5 the tile price one Bolt more at 5-8 players (variants.dart:20). Numbers lines kept.

Decisions:
- Line 156 "(f1)" was not in the brief's list of strings, but it is a job id and the brief's title is "no job ids"; removed.
- Line 221 was not in the named ranges; removed because the brief asks to fix any f1/f2/f3 hit before finishing.
- Line 178 "wave11" became "the fix-round review" and line 164 and 170 use "the review of the night_sim split" / "the review of the fix round", following the brief's suggested labels. The mapping (wave10 = split review, wave11 = fix-round review) is taken from the content of those reviews' findings.

## Self-check (review-rules part A)

1. Host setups: not applicable, docs only.
2. Kept state: not applicable, docs only.
3. Combination with other states: not applicable, docs only.
4. Only `REPORT.md` and this report were changed, both inside allow:.
5. Nothing was overstepped; no code touched.
6. Looks: not applicable, docs only.

Tests-first: exempt, documentation file, no code.

## Checks

- Grep of REPORT.md (case-insensitive) for `best|recommend|should|better|worse|f1|f2|f3|review-report|about 50|job f|fix job|wave10|wave11|(f1)`: after the edits, the only hit is line 195 ("rests on one 24 ms sample"), which is not about a closure and was left as is. No "best", "recommend", "should", "better" or "worse" found.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart file touched, so nothing to format, analyze or test).

## Hand-over

- Read: COMMON.md, REPORT.md 144-182 and 226-245, tools/sim/variants.dart 6-26, party_night.dart 100-115.
- Not run: no program, no tools/check.sh (as instructed).

## Questions

1. Line 195 (`run_sim_v5.dart:15-17`) uses "rests on" and asks the owner to pick the cap; it is outside the brief's named ranges. Leave as is?
2. Line 163 says "The must lines in REVIEW.md carry..." was replaced; I did not check REVIEW.md itself to confirm the closures, as the brief asks for the wording only.

## Suggestions

- The Musts section still has the two "Open" must lines; the owner may want the open items listed in the tools backlog.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

tune5 r3: wording fixes in REPORT.md

Rewrite the End night assumption as the owner's decision and name the
endNow path. Options 4 and 5 now state the actual change (variants.dart
17 and 20). The Musts section drops job ids and review file names, the
120-column count is 46 lines in tools/sim, and the two open must lines
say they are not closed in this batch. No number or rule changed.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 r3: REPORT.md wording fixed (End night, options 4-5, Musts without job ids, 46-line 120-column count); open: the two must findings of the wave reviews (split self-check, roadworks_places_test checks b, d, e) are not closed in this batch.

## Delete

- none
