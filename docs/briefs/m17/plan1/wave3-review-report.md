## Summary
small fixes
Counts: must 0, should 2, could 4.
1. C11 "The phone stays awake" names the wrong device: keep_awake.dart:29-30 keeps the host screen on.
2. The 2c intro (line 121) allows only a systest file or "not automated yet"; C11 and C15 now say "not in systest".
3. C10 cites party_night.dart:66, a code comment about remembered rows, not the night ending.
Checked and true: C2 cite stop_controller.dart:24 (stopGrace, 30 s); C3 :28 (lockInHold, 2 s); C4 night_text.dart:59 ("Closest to the Plaza"); C11 keep_awake_test.dart exists; C15 local_shop_panel_test.dart:293 title matches; C19 last_round_beat.dart has no Escape or key handler; C10 test title matches; no "stop_controller.dart:8" or "file not located" left in the plan; no new tests (docs only).

## Findings
- **should** docs/test/system-test-plan.md:135 C11 Must see "The phone stays awake" describes a phone, but keep_awake.dart:29-30 keeps the host screen on while controllers are connected → reword Must see to "the host screen stays on while a phone is joined".
- **should** docs/test/system-test-plan.md:121 the intro allows only a systest file or "not automated yet", but C11 (:135) and C15 (:139) say "not in systest (unit/widget test ...)" → add that option to the intro, or keep "not automated yet" and name the unit or widget test in the cell.
- **could** docs/test/system-test-plan.md:134 C10 cites party_night.dart:66, a code comment about rows that stay in the night, so it does not show the night going on → cite the code that continues the night, or keep :66 only for the greyed row.
- **could** docs/briefs/m17/plan1/f1-report.md:34 Question 4 cites a "13 not automated yet" count, but the plan has no such count (a Grep for "not automated yet" finds only table rows) → drop the reference or name the real count line.
- **could** docs/briefs/m17/plan1/f1-report.md:26 the brief's required read of docs/briefs/templates/COMMON.md was skipped (the report says so) → Claude decides whether the skipped read matters.
- **could** docs/briefs/m17/plan1/f1-report.md:1 run-findings.md records that f1-report.md has no Summary block; the f1 brief names none, and lines 1-60 have none → Claude decides whether the brief needed one.

## Decisions to confirm
- C11 and C15 moved from "not automated yet" to "not in systest (...)": this changes what the 2c "not automated" count means and is not in the intro (see Findings).
- C10 cite moved from the brief's party_night.dart:78 to :66: the worker's choice, disclosed; :78 is a doc comment about the City night start.
- C19 Automated? cell now holds a to-do ("find it before the first run") instead of a status: correct while no Escape handler is found.

## Could not check
- tools/mine.sh result in docs/briefs/m17/plan1/f1-report.md:20 ("ok, 0 files formatted"): no run log here, and I did not run it.
- docs/coding-guidelines.md and docs/review-rules.md: not read in full; the change is docs only and I checked the plan against the cited code, not against those rules.
- Suggestions in docs/briefs/m17/plan1/f1-report.md:38-39 (p1.md:15 C11 claim; server_game_host.dart:55 pointer): not verified; they are for Claude, not this job.

## Commit message — a draft
Record the wave3 f1 review of section 2c

Review of job f1 (plan1 section 2c row fixes) against its brief and the
guidelines. Two should findings: C11 names the phone where the code keeps
the host screen awake, and the 2c intro does not allow the "not in systest"
wording C11 and C15 now use. Four could findings. No code or plan text
changed by this review.

## Status row
plan1 wave3 review of f1: done, small fixes needed. Open: C11 Must see wording (host screen, not phone); 2c intro lacks the "not in systest" option; C10 cite :66 is a comment; f1 report Q4 cites a count that is not in the plan.

## Delete
- none
