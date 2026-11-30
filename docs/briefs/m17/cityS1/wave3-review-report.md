# cityS1 wave 3 review (f1)

## Summary
- Verdict: needs Claude
- Counts: must 2 · should 5 · could 2
- Top 3:
  1. tv_host_night_test.dart:95 un-skips the TV test that s2tv-report.md says to keep skipped until BUG 1 is understood; f1 shows no cause for BUG 1 and the test passed in two runs only.
  2. systest_support.dart:135 says three alternations "make a frame reach the host, one does not", but f1-report.md:11 shows three failed and five were needed.
  3. systest_support.dart:126 multiplies the real wait per settle by five (200 ms, was 40 ms), so until's 10 s clock limit spans about five times the real time, which contradicts f1-report.md:33 ("no wait window widened").

## Findings
- **must** tv_host_night_test.dart:95 the TV whole-night test is un-skipped although s2tv-report.md:54 says to lift the skip only once BUG 1 (intermittent loss of stop picks, 5+ phones) is understood, and f1 never shows that → keep a `skip: 'UNPROVEN: ...'` reason until Claude confirms the settle fix closes BUG 1, with a run that shows it.
- **must** systest_support.dart:135 the dartdoc says "measured, three make a frame sent by a phone reach the host, one does not", but f1-report.md:11 measured three failing (votes 1 of 2) and five passing → state the measured numbers exactly as f1-report.md:11 gives them, or drop the claim.
- **should** systest_support.dart:126 each settle without `done` now waits 5 × 40 ms of real time, so `until` (line 169, 10 s clock in 50 ms steps) takes about 5× the real time, against the brief's "do not widen a wait window" → cut the per-call real wait or record the change as a widened window in f1-report.md:33.
- **should** systest_support.dart:137 `_socketRounds = 5` is a count tuned by trial with no cause found (f1-report.md:25), which is a timing fix the guidelines reject (§2: find the order of events, or stop and report the race) → find the cause, or report the race as open in the status row.
- **should** phone_host_night_test.dart:32 the `_wireLimit` (60 s) is removed and picks now get the rig's 10 s clock limit (systest_support.dart:169), while the removed skip reason said a pick took over 50 s by game 4 (diff line 110 of `_bugSkip`) and nothing in f1 explains that → keep a run or a reason that shows the late pick is gone, or report the limit as unproven.
- **should** systest_support.dart:289 the `skip` parameter of `systestWidgets` has no caller (no `skip:` in test/systest except line 299) and the guidelines reject unused parameters (§2) → remove it, or have Claude confirm it stays as the brief asked.
- **should** next_start_vote_test.dart:19 `_voteTest` now runs the three un-skipped tests with no record of their failure on the base commit, although the f1 brief's tests-first exemption depends on that → add the base run's failure output to f1-report.md (the test names and their failure text).
- **could** next_start_vote_test.dart:72 test 2 now calls `flow.next()` after the vote, a change of the test's flow that f1-report.md:12 lists as a deviation; the assertions are unchanged → Claude confirms the new order (it matches the app's start card).
- **could** s4next-report.md:52 self-check item 4 says "the test file" but four test files and the harness changed → name the four files.

## Decisions to confirm
- systest_support.dart:137 `_socketRounds` is 5, not the brief's 3 (f1-report.md:11): 3 failed `next_start_vote_test`, the cause is not known.
- next_start_vote_test.dart:72 test 2 runs its vote before `flow.next()` (f1-report.md:12): the test now matches the app's start card, and the round's game is fixed when the how-to card opens.
- tv_host_night_test.dart:95 the TV test's skip is lifted against s2tv-report.md:54's condition (see the first must).
- phone_host_night_test.dart:32 the 60 s wire limit is gone and picks get 10 s of clock (see the should).
- systest_support.dart:289 `systestWidgets(skip:)` is kept with no caller, as the brief asked.

## Could not check
- I did not run any test or analyzer: the job is read-only, and f1 reports its own runs (f1-report.md:18-22).
- No record in f1-report.md or run-findings.md of the three un-skipped tests failing on the base commit; I could not confirm that they fail on the old code.
- The claim that the TV test without `systestWidgets` fails on pending fake timers (f1-report.md:7) cannot be checked by reading.
- Whether 5 alternations hold under load: the report gives two passes, and BUG 1 was intermittent (s2tv-report.md:31).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.
Review: wave 3 (f1) findings for cityS1

Read-only review of the f1 harness and un-skip job against the guidelines,
the review rules and its brief. Two musts (the TV skip against s2tv's
condition, the doc's measured counts) and five shoulds are open; no code
changed.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.
cityS1 wave3 review (f1): done, needs Claude; open: TV skip vs BUG 1, `_socketRounds` doc and cause, settle real-time cost, phone 10 s limit, unused `skip` parameter, base-run evidence.

## Delete
- none