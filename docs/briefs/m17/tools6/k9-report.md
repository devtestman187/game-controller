## Summary

k9: a job is over its turn cap when its turns are above the cap, or exactly the cap with worker rc = OVER_CAP_RC (1).
A clean finish at the cap (rc 0) is no longer a WARN. The new test was red first on the case that was wrong, then green.

Files changed:
- tools/run-wave.sh: turn_cap's test is now `[ t -gt cap ] || { [ t -eq cap ] && [ rc -eq OVER_CAP_RC ]; } || return 0`
  (was `t -ge cap`). The comment above it and the turn_cap header (:97-103) say what over the cap means.
  The file is 244 lines (was 243 before; under 250). Other arms, the 600-character one and OVER_CAP_RC's default are unchanged.
- tools/tests/run-turn-cap-test.sh (NEW): three cases, sourcing turn_cap from run-wave.sh as run-affected-test.sh does.

Tests (computed values: cap 30 from the brief's `turns: 30` line; the usage row carries 30 or 31 turns):
- Red before the fix (case 1 only, as the brief expected):
  `FAIL at the cap with result 0 is not over the cap`
  `| NOTE: WARN: job j1 used 30 turns, over its cap of 30 (its own checks passed; accepted)`
  `| RETURN: 0`  `| APPLIED: 0`
  Cases 2 and 3 passed before the fix too: 31 turns or 30 turns with rc 1 were already applied.
- Green after the fix: `PASS at the cap with result 0 is not over the cap`,
  `PASS one turn over the cap with result 1 and a report is over-cap applied` (31, rc 1, RETURN 0, APPLIED 1),
  `PASS at the cap with result 1 and a report is over-cap applied` (30, rc 1, RETURN 0, APPLIED 1).
  `RESULT: ok: 3 case(s) passed`
- Before the red run I found a harness problem of my own: mktemp gave a Windows path, and usage's awk `index of column 10 in b`
  did not match it, so every case returned early. The fix is `tmp="$(cd "$tmp" && pwd)"` (the same trick as
  run-affected-test.sh). The red above comes after that fix.
- `bash tools/tests/run-jobs-split-test.sh`: `RESULT: ok: 13 case(s) passed`; it prints `the sizes hold (runner 380 <= 380, wave 243, steps 249 and review 171 < 250)`.
  This run was before my two-line header reflow, so the wave line says 243; the file is 244 now.
- `bash tools/tests/run-limits-wire-test.sh`: `RESULT: ok: 4 case(s) passed`.
- Seconds per run: not timed.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (shell only, nothing to format or analyze). Run after each fix: last run after the final edit.

Departures from the brief:
- The brief names the condition at :109; in this file the condition is at :111 (:109 is the `cap=` line). I changed :111 and its comment.
- The brief says to end the report with three sections; COMMON.md asks for `## Hand-over`. Both are here, Hand-over is just before the three.

Self-check (review-rules part A, one line each):
1. Hosts: not applicable (shell only); the turn cap is per job and runs under every host the runner drives, and run-jobs-split and limits-wire cover the runner's path.
2. State: the cap is a per-call decision in turn_cap; `CAP_APPLIED` is set to 0 at entry and 1 only on the over-cap apply path (run-turn-cap-test.sh case 2/3).
3. Combinations: the over-cap branch and the rc 0 WARN branch are unchanged except for the `t -eq cap` case, which now returns 0 at once (run-turn-cap-test.sh case 1).
4. Folder: only the allowed files changed.
5. Stops: none.
6. Looks: not applicable (no UI).

## Hand-over

Done, all three checks green. Open question below: a worker at its cap with rc 0 is now judged on its own result only, which is what the owner asked. The rc 1 case still needs the finished Summary and cap_verify to be applied.

## Commit message — a draft

runner: over the turn cap is cap+1 turns, or the cap with rc 1

Turns exactly at the cap with a clean result (rc 0) were accepted with a WARN
"over its cap". Only the cap's own exit (OVER_CAP_RC, rc 1, measured cap+1 turns)
is over now, and more turns than the cap. turn_cap in tools/run-wave.sh tests that.
New tools/tests/run-turn-cap-test.sh: case 1 red before the fix, 3 cases green after.

## Status row

k9 done: turn_cap counts a job over the cap only above the cap or at it with rc OVER_CAP_RC; run-turn-cap-test.sh (3 cases) green; size and limits-wire tests green. Open: none for this job; OVER_CAP_RC and the turn limits are unchanged.

## Delete

- none

## Questions

1. Does the owner want the over-cap note at exactly the cap (rc 1) to say "over its cap of 30" when it used 30 turns? Today it does; the text is unchanged.
2. Should run-turn-cap-test.sh also be listed in the suite that runs it, so a regression fails the check? I did not add it to any suite, since the brief did not name one.
