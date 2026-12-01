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
