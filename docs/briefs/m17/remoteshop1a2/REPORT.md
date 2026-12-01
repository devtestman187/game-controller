# remoteshop1a2 REPORT (PARTIAL: k3, k4, k5 landed; k2, k6, k1 not landed)

Base b70fdb58 (pushed). Nothing pushed, tagged or built. Spec: E:/AI/m17-scoping/remoteshop1a2-spec.md.

## Commits
- daf489b8 k7 pre-batch harness fix (NOT a job; own commit): heartbeat timeout 5 min in the systest harness, real-clock guard test; proof 5/5 under load, check -j 3 pass, j1 mutation still caught.
- 11fa6019 k3 (Haiku, 39 turns, 5 min): "the same level again" only for the same tier; new reason levelChanged "a different level this time"; Candy Harbor. Accepted as is (owner); one new caption (up and down not told apart).
- 89644197 k4 (Sonnet, 54 turns, 5 min): HostMusic.holdSilent/release counter above every branch, CityStopPanel takes it, log lines "Map stop opened/closed", audio6a REPORT + code-health corrected.
- k5 (Haiku, 76 turns vs cap 60, 14 min; WARN over-cap accepted, its checks green): clientKeepAwakeProvider (60 s window), mounted by a root listen. Committed BY ME after the runner stopped on k6's leftover (the runner had not applied it); phone suite run cached-pass plus new file passes.
- Review/verdict commit with k4 guard labels and k3 test renames, then batch docs.

## Not landed
- k2 (Sonnet, 62 turns, 8 min): STOP per spec: on a phone host's night Bumper Round results the phase is already RoundPhase.none, no pad is built (find dpad = 0), nothing is drawn over Next. Cause is not roundPhase; I did not look further (owner: stays OUT, no second try, test not committed; parked patch kept at .dart_tool/run-jobs/docs_briefs_m17_remoteshop1a2/parked-k2.patch). OPEN, tester finding (not an owner sighting): the pad rects overlap Next in theory (Next 2908.99 px2, End night 5746.62 px2 at 852x393) but are not drawn; and a RenderFlex overflow of 31 px at the bottom at 640x360 on that screen, screen not identified. k2's PNG claim: the two before PNGs exist and open (I looked at 852x393: results card over the app background, no pad); the worker could not open them (read refused, see Refusals). Other games' results not checked.
- k6 (Sonnet, 65 turns, 9 min): its tests passed, but the worker's report says "the shell refused an env-var prefix (K6_PHASE=before)", worked around by flipping a default. Per the rule: job stopped, NOT committed. The runner also stopped on a debug leftover (debugPrint in score_row_reason_test.dart:167, which the brief asked for: brief fault). Patch kept: docs/briefs/m17/remoteshop1a2/k6-parked.patch (before/after PNGs in the renders folder, not reviewed as accepted). No mutation run for k6.
- k1 (Sonnet, ladder 1 after the refused first attempt, 112 turns vs cap 110, 15 min): worker rewrote the change itself (no git); its checks passed (45 touched tests; only night_vote_screen_test needed seeded players), but result 4: a stray k1run.tmp in the repo root, and its `rm` was denied (refusal, run command). Job stopped, NOT committed, k1run.tmp left (I did not run the refused command; it is only in the job worktree, not in m17). Patch kept: docs/briefs/m17/remoteshop1a2/k1-parked2.patch (867 lines incl. report). No mutations, renders or flips run for k1. Worker question 1: waiting label overflowed the framed TV footer by 263 px, made both buttons Flexible (label may ellipsize when crowded).

## Refusals (grep of every report and log for refus/permission/approval/denied)
- k3, k4, k5: none.
- k2: "couldn't open the PNGs (no read permission)": a refused READ, not retried, nothing changed: listed, job carried on (it stopped for another reason).
- k6: shell refused an env-var prefix, worked around: job stopped.
- k1: `rm k1run.tmp` denied: job stopped. Earlier driver: k1 first attempt `git apply` refused.
Failure classes: k1 attempt 1 brief; k2 spec stop (cause); k6 gate/brief (print asked, env var) plus refusal; k1 now capability (over cap) plus refusal.

## Overlaps with k1
None of k4/k5 touch k1's files. k6's parked patch touches phone_fit_matrix? No: k6 files score_row*, night_final_test (k1 allows none of them). k1 allows phone_fit_matrix_test and others; k1's own change touched only night_vote_screen_test among pinned tests.

## Mutations (MUTATIONS.md, real output)
k5 never released: 6 fail; k5 never taken: 8 fail; k4 hold removed: 6 fail (3 pass: the two guards plus one). k3 reason, k6 old width, k1 flips: not run (k3 reason mutation not run: no time after the stops; k6/k1 not landed).

## Review triage
REVIEW-VERDICTS.md (k3 verdicts, k7 clean, k4's 11 findings). k4 city_audio_test "every City file is bundled and credited" is NOT failing on the batch tip (19/19 pass, run Dec 1). Open k4: 300 ms fade tail before lobby returns, round loop restarts from the top after a hold during a round, hold x pause/Get ready/results untested, ear checks (iPhone host, lock during a stop, TV host) needed. Not "verified" by tests.

## Deviations
Runner restarted 4 times; k6/k5 wave stopped at the leftover check so k5 was committed by hand (no apply-job) after the check; hand-fixes in run.log: one logged line for k5. k2 and k1 patches are the runner's/job-worktree outputs. Briefs for k4/k5/k6/k1 had git commands removed (k4:14, k6:13) and k1 rewritten (owner "All A").

## Metrics
JOB             WORKER MODEL             TURNS  IN   OUT   CACHE MINUTES WALL RESULT
k1              claude claude-sonnet-5-5   112 142 45483 6656239    14.8 15.4 4 (subtype=success, terminal_reason=completed)
k2              claude claude-sonnet-5-5    62 106 21133 3172329     8.3 11.5 5 (subtype=success, terminal_reason=completed)
k3              claude claude-haiku-5-5     39  34 36543  843618     5.4  6.1 0 (subtype=success, terminal_reason=completed)
k4              claude claude-sonnet-5-5    54  52 17691 1377908     4.9  5.7 0 (subtype=success, terminal_reason=completed)
k5              claude claude-haiku-5-5     76 114 62019 4246108    14.3 17.4 0 (subtype=success, terminal_reason=completed)
k6              claude claude-sonnet-5-5    65  94 30674 3180364     9.0  9.8 0 (subtype=success, terminal_reason=completed)
wave1-k4-review claude claude-haiku-5-5     22  26 22653  540926     1.9    - 0 (subtype=success, terminal_reason=completed)
wave1-review    claude claude-haiku-5-5     32  32 35211  761132     2.8    - 0 (subtype=success, terminal_reason=completed)

Sonnet share: 4 of 6 jobs (k1, k2, k4, k6) as the brief tags (layout/flow tests).

## Checks
- tools/check.sh --no-cache (serial) at tip 424bdaf0: All checks passed (1023 s, 0 cached).
- tools/check.sh -j 3 at the same tip: All checks passed (346 s, 4 cached).
- agent-cost since 00:08: total $16.58 (opus 5.43, sonnet 7.45, fable 3.29, haiku 0.41).

## Open items / owner questions
- k1 (Start waits for a player; the owner's real bug): code written and its tests pass, held only by a denied `rm` of a stray file and the turn cap. Owner/coordinator: run it again as a job whose brief forbids any temp file in the repo root?
- k6 crown reason: tests pass, held for a worker shell refusal; patch k6-parked.patch.
- k2: tester finding; 31 px overflow at 640x360 on the night results screen.
- Not verified: all audio by ear (k4), k5 wakelock on devices, k3 caption on the scoreboard in a widget test.
- Lessons candidates: (1) briefs must not ask for debugPrint or env-var prefixes (runner forbids them); (2) workers leave no temp files in the repo root; (3) runner stops a whole wave on one job's leftover and does not apply the sibling.
- Proposed lessons: 3 (not written to the kit). Calls: driver about 55; waiters 4 (9, 7, 11, 2 wait-run calls).

## proc-sweep
ORPHAN 59740 flutter_tester 264606s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
no background command of mine is still running
