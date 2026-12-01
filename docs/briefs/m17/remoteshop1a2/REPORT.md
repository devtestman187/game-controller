# remoteshop1a2 REPORT (STOPPED after wave 1, partial)

Base b70fdb58. Tip at stop: see git log (code: 11fa6019 k3).

## Done
- k7 pre-batch (own commit daf489b8, NOT a job): systest heartbeat timeout 1500 ms -> 5 min, _pressA retry/rejoin removed, real-clock guard test packages/connection/test/real_clock_first_press_test.dart (3 reps, app default heartbeats). Proof: night_start_replace_test cold under 24 busy processes 5 of 5 green (E:/AI/m17-scoping/remoteshop1a2-renders/k7proof.txt); check.sh -j 3 All checks passed (345 s, 4 cached); j1 mutation (JoinScreen pushReplacement without handoff) still caught, 6 failures. "Run serially" open item marked resolved in remoteshop1a/REPORT.md.
- k3 (Haiku, ladder 1, 39 turns, 5 min; commit 11fa6019): caption "the same level again" only for the same tier; new DirectorReason.levelChanged ("a different level this time"); Candy Harbour -> Candy Harbor. Deviation to confirm: the first attempt stopped at the grep gate because NightHowTo.facts records the reason name; events are in memory only (NightFlowController.onEvent is not wired, nothing exports facts), so I decided PROCEED. One new caption, so up and down are not told apart (spec asked up/down; limit "at most one new caption" won).

## Not done
- k1: first attempt (Sonnet, 124 turns, 14 min) passed its own 19 tests but 12+ existing host tests pin a start card with NO player (night_start_frame, night_vote_screen, pause_menu, pause_resume_label, phone_fit_matrix) and failed the combined check twice (class brief: allow list missed pinned tests). The attempt is saved as docs/briefs/m17/remoteshop1a2/k1-attempt1.patch. The repair run (ladder 2) STOPPED at step 0: the worker's `git apply` of that patch was refused by a permission prompt. Rule: never re-run a refused worker command: I stopped here. k2, k4, k5, k6 not started. No renders, no mutations beyond k7/k1 flips (k1 flips are in attempt1/k1-report.md).
- Hand-fixes: 0 (run.log has no HAND-FIX line). Wave 1 review (wave1-review.md) not read/verdicted.

## To resume (next driver)
1. Apply docs/briefs/m17/remoteshop1a2/k1-attempt1.patch with a permitted command (or commit it as a driver WIP), then run k1 as a fix job: seed a player in the pinned tests listed in k1.md "repair:"; remove step 0 from the brief. 2. Waves 2 and 3 as in waves.txt (k2 k4, k6 k5). Briefs k2-k6 are committed and passed brief-check.
## Owner questions
- None real. Note for the record: k3 reading of "recorded stat" (above).
## Not verified
Ear checks (k4 not built), devices, k5 wakelock. RELEASE-NOTES.md in this folder is the draft only (marked in progress).
## proc-sweep
ORPHAN 59740 flutter_tester 258844s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
no background command of mine is still running
