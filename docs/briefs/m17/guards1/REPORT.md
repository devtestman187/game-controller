# guards1 report (stages 1 to 4; not pushed, held for the owner)

Range cbf0e612..8b24af48 for the jobs (main's hand edits come after). No push, tag, build or sync-agents. The stage 1 text (the runner's first, stopped run) is kept below, unchanged except for this header.

## Result
All 17 jobs of done.txt are committed (f1, g2b and g2d were later reverted; f1's scope was redone by f3, g2b by g2b2, g2d by g2d1 and g2d2). The refusal guard is wired into the runner and its tests, with known gaps (REVIEW-VERDICTS.md: no row on limit_stop/idle_stop, fail-open at run-wave.sh:20); verify-batch passes after the owner's answers (rows and owner: lines below); thumb-verify: FAIL on records, then FAIL on two verdict lines (marked in docs Dec 1); the run after this commit decides the push.

## Jobs
| job | commit | note |
|---|---|---|
| g1 | 86af1e5b | refusals.dart |
| g3 | 4e19803a | brief-check worker rules |
| f1 | beea06d6, reverted 8925326b | refused redirect |
| f2 | a9b510ea | |
| f3 | d563a1d8 | |
| f4 | 5b128de3 | the owner's one repair |
| x1 | 8c520942 | nested xargs |
| g2a | b4e9e91e | run-refusals.sh |
| g2b | 7503e143, reverted cd65cde9 (owner 2B) | |
| g2c | 7b582588 | run-wave-lib.sh |
| x2fix | a4236903 | fixture exit, 30 s limit |
| g2b2 | b4e8bd3c | verify-batch checks |
| g2d | ea6a1282, reverted 2778d400 (owner 1A) | |
| g2d2 | bf2fe2d5 | review hook |
| g2d1 | ddb21a61 | runner wiring |
| g2e | aba48978 | cases for review STOP and leftovers |
| g2f | f80400a5 | a STOP noted after the last stop (owner "A") |
Hand commit: f48034ab (flash.sh prompt sentences; owner, stage 2 answer "1A, 2A", M17b-batches.md:369). Its `owner:` line is under Owner answers.

## Corrections to the stage 1 text below
- Class line: it counts 45 refused commands by the old reading ("only f1 had a stop-class refusal in a job"). The checker that the owner approved counts them in the raw logs (docs/briefs/m17/guards1/flash-*.log, the log of the last try for f4 and g2 only): f1 1, f2 3, f4 1, g1 4, g2b 2, g2c 1, g2d 4, g3 1 STOP in jobs (17); wave1 1, wave2 3, wave3 3, wave5 2, wave6 1, wave7 4, wave8 1 STOP in reviews (15; 32 in all); f1 1, f2 4, f3 1, f4 1, g1 1, g2 2, g3 1, x1 1 and reviews (run-review 2, wave1 2, wave2 1, wave4 1, wave8 2, wave9 1) COUNTED (21). The earlier tries of f4 and g2 are not in it (only the last try's log is kept as the wrapper log), so these are minimums. They replace the class line of stage 1.
- Missed timeouts: tries 1 and 2 of g2 also ended with `TIMEOUT tools/tests/run-wave-test.sh (120s)` in their checks (tools.log of 09:28 and 09:37 for try 1, 10:18 and 10:27 for try 2); the report named only run-jobs-split-test and run-affected-test.
- The run review of stage 1 ran after all (REVIEW.md, range cbf0e612..54e970f8) and was billed over 100k tokens ($0.0829 against $0.0537 at the under-100k rates, raw log /tmp/flash-20261201-130916-1799489.log). A run review 2 was done by two Haiku readers for main (REVIEW-VERDICTS.md).

## Check
The full check (`tools/check.sh --no-cache -j 4`) runs after main's hand edits; its line goes to run.log. Release notes: no tester-visible change (RELEASE-NOTES.md).

## Refusals of stages 2 to 4
g2d1, g2d2, g2e, g2f and their reviews (wave 9 counted 1; waves 10 and 11: 0): REFUSALS.md holds the runner's rows from g2e on. The earlier jobs ran before the guard existed and have no rows, so verify-batch FAILs `refusals`; main adds no rows without the owner's word.

## Owner answers (held-push report, Dec 1 18:15)
The rows above the guard's own rows were added by main from the saved logs (the guard did not exist when those jobs ran).
owner: f1: 1 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: f2: 3 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: f4: 1 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: g1: 4 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: g2b: 2 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: g2c: 1 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: g2d: 4 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: g3: 1 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: wave1: 1 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: wave2: 3 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: wave3: 3 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: wave5: 2 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: wave6: 1 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: wave7: 4 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: wave8: 1 STOP refusal(s) accepted without review of each: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: 8925326b (revert of f1): hand commit accepted: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: cd65cde9 (revert of g2b): hand commit accepted: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: 2778d400 (revert of g2d): hand commit accepted: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: f48034ab (worker prompt sentences): hand commit accepted: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: 5d754b36 (main's hand edits): hand commit accepted: "All your picks" (held-push report 2A, Dec 1 18:15)
owner: a8f2ff69 (git grep denies and the search sentence): hand commit accepted: "All your picks" (held-push report 2A, Dec 1 18:15)

## Not done
Main's hand edits (tools/flash.sh deny, agent files, driver kit), the live probe, thumb-verify and the held-push report: see the batch log in E:/AI/m17-scoping.

---
(stage 1 report, kept as it was)

# guards1 report (STOPPED: g2 failed its combined check three times; owner decision needed)

Range cbf0e612..HEAD. Runner started from a copy (tools/run-live.patch, removed) for the g2 tries. Never exported CHECK_*. No push, tag, build, sync-agents.sh.

## What is on the tip
| job | result | turns/min | ladder |
|---|---|---|---|
| g1 refusals.dart | committed 86af1e5b | 56 / 17 | 1 |
| g3 brief-check worker rule | committed 4e19803a | 33 / 7 | 1 |
| f2 (review fixes of g3) | committed a9b510ea | 44 / 6 | 1 |
| f1 | committed beea06d6, REVERTED by 8925326b (refused redirect to /tmp, left out of its report); f1.md and f1-report.md kept as evidence | 32 / 9 | 1 |
| f3 (f1's scope redone, plus fail-closed options, variables, one for loop, tools/tests scripts) | committed d563a1d8 | 55 / 19 | 1 |
| f4 (one repair of the wave 3 musts) | try 1 check TIMEOUT (refusals-test.sh over 120 s, class brief), try 2 committed 5b128de3 | 32 / 6 (try 2) | 2 |
| g2 runner + verify-batch | NOT COMMITTED: 3 tries, combined check failed each time | 91/29, 86/30, 84/25 | 1, 2, 3 (Sonnet) |
Failure classes: f4 try 1 brief (test too slow for the 120 s script limit); g2 try 1 brief (run-wave.sh 266 lines, pinned under 250 by run-jobs-split-test.sh); g2 try 2 capability/brief (run-wave.sh sourced alone under set -u by run-affected-test.sh); g2 try 3 gate (run-wave-test.sh takes 123 s, limit 120 s; it passes: 11 cases ok). Evidence: g2-try1/2/3-report.md, evidence-g2-try3/ (diff and the two new files of try 3, not applied).
Reviews: wave1-review, wave2-review, wave3-review, wave4-review reports; verdicts in REVIEW-VERDICTS.md. The run review (end of run) did not run (no DONE).

## Findings
Wave 3 (f3): 4 verified must, repaired by f4 once (the owner's one repair). Wave 4 (f4): 1 verified must, NOT repaired: nested `xargs xargs find . -delete` and `xargs xargs sed 'w /tmp/x' ...` are COUNTED again (f4 removed the recursion). Open, in docs/code-health.md; owner question 2. Other leftovers (shoulds, coulds, f2's) are in docs/code-health.md with the numbers (Nov 29 to Dec 1 logs, measured before f3: 134 runs would stop, 43 only for harmless forms). Wave 2 reviewer's dots-ellipsis claim is wrong: I ran the old rule (ca5d9545) in a scratch copy; `dots-ellipsis`, `parent-path`, `non-ascii-*` all PASS on the old code, as f2-report says.
Real/fixed/deferred: 11 must found in 4 reviews (2 f1 holes by f3, 4 by f4, 1 open, 2 invalid/other as in verdicts).

## Refusals (every refused command, read from permission_denials; class by the owner's rule)
Rows first listed by the previous driver (6 runs, 23 commands; sums to the class line): g1 5, g3 2, wave1 review 3, f1 2, f2 7, wave2 review 4 (details in DRIVER-NOTES.md).
Later runs (22 commands): f3 1 (grep -o ... k5.json | grep | cut: read); wave3 review 3 (a Read of a mistyped path outside its folder; two `out="$(bash tools/tests/refusals-test.sh 2>&1)"; echo ...` NAME=value assignments); f4 try 1 6 (listed in its report, its JSON had no denials: a resumed run, so UNKNOWN: sleep 100 then cat, sleep 60 then wc, tasklist, ps -W, a bash|grep;echo $(...) line, an awk count, a Monitor until loop: waits and reads); f4 try 2 2 (an awk pipeline, `time ( ... )`); wave4 review 1 (grep ...; wc: read); g2 try 1 2 (`command -v dart; ls ...|tr`, `command -v dart`); g2 try 2 5 (echo with ${..:-unset}, `env | grep WORKER`, `unset WORKER && bash tools/tests/run-wire-test.sh ...`, two with `<(...)` process substitution); g2 try 3 2 (a `cd docs/briefs/...; ls; cat ... | head`, a `grep -n ... ; wc -l ...` read).
By class (45 commands in 14 runs): redirect outside the worktree 1 (f1, reverted); NAME=value assignment 3 (wave1 review s=, wave3 review out= twice); Read outside the folder 1 (wave3 review); `unset WORKER &&` 1 (g2 try 2, not an env prefix, listed); write/delete/move/git write/sed -i 0; harmless reads, runs and waits 39 (21 + 18). 1+3+1+1+39 = 45. UNKNOWN rows: preflight (no log line), f4 try 1 (resumed). Preflight: flash.sh prints no worker log line for it.
Only f1 had a stop-class refusal in a job; its result was reverted. The three NAME=value cases and the Read are in reviews (listed, went on); `unset WORKER` in g2 try 2 was not kept anyway (the job failed its check and was rerun).

## Not done (blocked by g2)
g2 (runner use of refusals, P5, verify-batch checks, driver-kit paragraph), 5 of 8 MUTATIONS (the three on committed code are in MUTATIONS.md: UNKNOWN as 0 caught by short-long-run, redirect counted caught by k1/k5/k6, git apply passing caught by git-apply; still open: STOP not parking, result 4 or turn cap turning STOP into ok, sibling not committed, leftover stopping the wave, verify-batch not failing on a missing row), the full `check.sh --no-cache -j 1`, batch-close (no "full check:" line in run.log), tracker (none). verify-batch would FAIL this batch (no full check line). Release notes: no tester-visible change.

## Owner decisions (exact text in the hand-back)
1. g2 gate: run-wave-test.sh needs 123 s, the script limit is 120 s.
2. nested xargs hole, repair on the owner's word.
3. For the record (decided by brief, not by me): `bash tools/tests/<name>.sh` counts as a routine command (any script a worker can write there runs unreviewed); `${PIPESTATUS[n]}` is allowed in any echo word; a `$` before a quote and `filesystem` in an awk program are STOP (fail closed); sed `-f` is STOP.

## Counts
Driver calls about 70; waiters: 6 thumb-wait runs of 8 to 20 calls each. Wall time about 5 h 30 min (05:5x to 11:3x). Proposed lessons: 0 added. Sonnet share 1 of 8 runs (g2 try 3, ladder 3 per the kit).
no background command of mine is still running
proc-sweep (--since my start): 1 orphaned flutter_tester (pid 59740, age 3.4 days, not mine, left running).
