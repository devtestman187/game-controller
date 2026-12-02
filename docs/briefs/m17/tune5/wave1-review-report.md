## Summary

Verdict: needs Claude (the one open point is whether the owner's "only with the study's batch" timing applied; the comment itself is correct).
Counts: must 0, should 1, could 2.
1. The owner line says the saveBonus fix waits for the study's batch; the job made the edit anyway and listed it under Decisions (rules.dart:102).
2. The new comment matches `saveBolts` (city_night.dart:158-163, callers stop_controller.dart:143 and :360; 30 s from stop_controller.dart:20): verified true.
3. The diff is comment-only: one line removed, two added, no code or value change; the job's self-check lines hold against it.

## Findings

- **should** packages/party_host/lib/src/city/rules.dart:102 The job's owner line reads "Fix the stale saveBonus comment ... only with the study's batch", and the job committed the edit (a21f9e16) on its own reading of the `do:` section → Claude confirms with the owner whether the batch timing applies; the comment text itself needs no change.
- **could** packages/party_host/lib/src/city/rules.dart:102-103 The new doc says what the bonus is and when it is paid, not why it is paid on top of the held Bolts, against docs/coding-guidelines.md:93 ("Comments explain why, not what") → add a short reason clause if Claude wants the rule met, or accept the brief's wording as written.
- **could** docs/briefs/m17/tune5/t4-report.md:5 The Summary says the comment "was lines 102-103, now 102-103"; the old diff shows one comment line (102) and `saveBonus` at 103, so the "was" range is wrong → write "was line 102, now lines 102-103".

## Decisions to confirm

- Proceeding with the edit despite the owner line "only with the study's batch" (t4-report.md Decisions, first entry): the job read the line as a note for the batch runner; if the owner meant hold, the commit a21f9e16 is premature. Why it matters: it changes whether this comment lands now or with the batch.
- Wording "absent seat, or no choice when the 30 s ends" follows the brief's wording; it matches stop_controller.dart:20 (30 s) and :143 (absent seats saved at once), so it is accurate.

## Could not check

- docs/review-rules.md: not read in full; I checked only the job's self-check lines (part A items 1-6) against the diff.
- docs/coding-guidelines.md: only the comment rule (line 93) was checked; the other rules do not apply to a comment-only diff.
- run.log (docs/briefs/m17/tune5/run.log) shows t4 finished after 8 turns against the brief's expected-min of 15 and records no check results, so the "465 tests pass", "format ok" and "analyze ok" claims in t4-report.md are not verified.
- Whether the owner's "only with the study's batch" line means hold or only a note: cannot be judged from the files.
- run-findings.md: does not exist in docs/briefs/m17/tune5/ (not read).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
tune5: review wave 1 (t4), findings only
```

No code or document changed by this review; the only file written is this report.

## Status row

tune5 wave 1 review: t4 reviewed; verdict needs Claude (owner's batch timing for the saveBonus comment fix unconfirmed; one report line about the old comment range to correct); open: those two points.

## Delete

- none
