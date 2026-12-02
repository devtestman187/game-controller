# tools6 run review (read-only)

## Summary

Verdict: **one fix batch** (plus one design question: the G9 new-file rule, see Open questions 1).
Counts: must 2 · should 17 · could 13.

Top five:
1. **must** tools/tests/run-turn-cap-test.sh:55 and :62: cases 2 and 3 pass on the old `-ge` code, so they are not red-first.
2. **must** tools/tests/refusals-test.sh:168-171: four of the nine new cases pass on the old checker.
3. **should** tools/brief-check-rules.sh:17: `turns: about 50` on a Haiku brief passes silently (the error is hidden by `2> /dev/null`).
4. **should** tools/run-wave.sh:194: the refusals guard reads HEAD only, so a commit that deletes run-refusals.sh turns it off with no line.
5. **should** tools/refusals.dart:283: the `isGrep` gate has no test; removing it keeps all nine k7 cases green.

Dropped as fixed: the killed-row column and its fixture (verify-batch.sh:155, verify-batch-test.sh:195 now read `$2` and `killed`).
Hand-fixes: run.log has no `HAND-FIX` line. The driver's wave2 review re-run (run.log:109) is logged, not a code change.
Owner questions: G9 new-file rule vs the briefs; whether a superseded STOP row may pass without an owner line.

## Findings

- **must** tools/tests/run-turn-cap-test.sh:55 and :62 cases 2 (31 turns, rc 1) and 3 (30 turns, rc 1) pass on the old `t -ge cap` code (both give RETURN 0, APPLIED 1) → say they are regression guards in k9's report, or add red cases; G9 says new tests fail on the code as it was. (from: k9, wave3 review)
- **must** tools/tests/refusals-test.sh:168-171 `stop-git-diff-quoted-output` and the three `counted-git-*` cases pass on the old checker (`--output=` already STOPs; plain grep/log words were COUNTED before) → label them as guards in k7's report, or add red cases. (from: k7, wave3 review)
- **should** tools/brief-check-rules.sh:17 a non-digit `turns:` (`about 50`) makes `[ ... -gt 35 ]` error, the `2> /dev/null` hides it, and the Haiku FAIL is skipped → reject any non-digit value before the compare and add a case `turns: about 50` FAILs. (from: k2, wave1 review)
- **should** docs/driver-kit.md:37 still sizes Haiku jobs at `turns:` 60 and 45, which the new rule FAILs → Haiku max 35, and say to split above that. (from: k2, wave1 review)
- **should** tools/run-wave.sh:194 the guard checks `HEAD:tools/run-refusals.sh` only, so a commit that deletes the file turns the guard off with no line (the fixture at tools/tests/run-wave-refusals4-test.sh:49-53 does exactly this) → Claude decides: also check history, or state the limit in the comment above it. (from: k4, wave1 review)
- **should** tools/refusals.dart:283 the `isGrep &&` gate on the `-O` and `--op` checks has no test; removing it keeps all nine cases green, and `git log -O x` would STOP → add `denial counted-git-log-O COUNTED 'git log -O x'` after tools/tests/refusals-test.sh:171. (from: k7, wave3 review)
- **should** tools/fmt.sh:30 and :32 the symlink refusal and the outside-by-symlink check have no live test (fmt-test SKIPs both) → Fixed, unverified: needs device check (run them on a machine with symlinks before relying on them). (from: k3, wave1 review)
- **should** tools/tests/brief-check-rules-test.sh:33 no case for a brief with no model line and `turns: 36`, though the rule says no model line counts as Haiku → add `case_ turns-no-model-36-fails 1 'FAIL turns j' '' 'turns: 36' '1 Add a field'`. (from: k2, wave1 review)
- **should** tools/verify-batch.sh:168 the OK line says "none UNKNOWN" while a killed UNKNOWN row with an owner line now passes → reword it, e.g. "no UNKNOWN row except killed rows with an owner". (from: k5, wave2 review)
- **should** tools/run-refusals.sh:2-7 the header says one row per run from the worker log; it does not say that a killed row is written with no log → add one sentence. (from: k1, wave2 review)
- **should** tools/run-stop.sh:9-14 the header lists what STOP.md holds but not the FAIL and TIMEOUT lines quoted in the repair note (added at :138-148) → add them. (from: k6, wave2 review)
- **should** tools/tests/run-stop-test.sh:240-248 the new quote test has four quoted lines, so it never reaches the `(+N more)` cut or the tail cap; `[ "$n" -le 40 ]` at :248 hard-codes the default STOP_MAX_LINES → add a case with more FAIL lines than STOP_MAX_LINES - 10 and compare with `${STOP_MAX_LINES:-40}`. (from: k6, wave2 review)
- **should** tools/run-wave.sh:102 the turn_cap header says "over the cap with any other result: a park line and 1", but :120-125 accepts rc 1 at the cap with a Summary and returns 0 → name that path in the header. (from: k9, wave3 review)
- **should** tools/tests/run-turn-cap-test.sh:62 (insert after) no case covers the cap with a result other than 0 or 1 (run-wave.sh:114 returns 0 for it) → add `turn_case at_cap_other 30 30 2` expecting RETURN 0 and no park. (from: k9, wave3 review)
- **should** docs/briefs/m17/guards1/refusals-rules.md:20 the git rule lists only `--output`, `--output=` and `-c`, but refusals.dart now also STOPs `--outp*`, grep `-O` clusters and grep `--op*` → update the rule line (outside k7's allow list; Claude decides). (across jobs)
- **should** docs/briefs/m17/tools6/k9-report.md:9 "was 243 before" is wrong: `git show 01207b5d:tools/run-wave.sh` is 241 lines and k9 adds 3 (now 244) → correct to 241. (from: k9)
- **should** docs/briefs/m17/tools6/f1-report.md and k1-report.md have no `## Summary` heading (f1 also has no `## Hand-over`); COMMON requires them → add them. (from: f1, k1)
- **should** docs/briefs/m17/tools6/f1-report.md:22 and k5-report.md:30 the green claims rest on `tail -n 30` with no exit code (k5 Question 4 says so) → re-run with `; echo rc=$?` and quote the case count before the row says green. (from: f1, k5)
- **should** tools/tests/verify-batch-test.sh:169 (across jobs) the k5 block adds tests to an existing file; the G9 rule says new tests go in a new file. Five briefs allowed existing files (k1, f1, k2, k5, k6, k7, k9), so Claude decides whether the rule stands. (across jobs)
- **could** tools/tests/run-wave-refusals4-test.sh:57 the name "a repo that never tracked run-refusals.sh" is wrong for case 2, which commits the file and then `git rm`s it (line 53) → rename to "not tracked at HEAD". (from: k4, wave1 review)
- **could** docs/briefs/m17/tools6/k3-report.md:39 "only the four allowed files changed", but k3.md:15 allows three → correct the count. (from: k3, wave1 review)
- **could** docs/briefs/m17/tools6/k9-report.md:32 says the condition is at :111; it is tools/run-wave.sh:114 → correct the location. (from: k9, wave3 review)
- **could** docs/briefs/m17/tools6/k4-report.md (file level) no seconds figure for the runs, though k4's brief item 5 asks for them → state the seconds or say why not. (from: k4, wave1 review)
- **could** tools/run-guard.sh:30, :44 and :46 the default `10` for RUN_JOB_IDLE_MIN is written three times → one named default at the top. (from: k1, wave2 review)
- **could** tools/run-stop.sh:142, :148 and :162 bare offsets `10`, `9` and `7` in the quote and tail caps (style debt) → name them when the file is next touched. (from: k6, wave2 review)
- **could** tools/check.sh:233 and tools/run-stop.sh:38 the same FAIL/TIMEOUT pattern is kept in two files by hand → one source, or a test that they are equal. (across jobs)
- **could** tools/run-refusals.sh:34 and :66 the REFUSALS.md header printf is written twice (refusals_killed copies refusals_scan's) → one helper. (across jobs)
- **could** docs/dev-tools.md:464 says STOP.md keeps selftest's FAIL lines; it does not mention TIMEOUT or the repair-note quotes → update when the doc is next touched. (from: k6, wave2 review)
- **could** tools/run-wave.sh:194 `git cat-file` runs in the runner's current directory, not in `$dir`'s repo → confirm, or pass the repo path. (from: k4, wave1 review)
- **could** tools/tests/verify-batch-test.sh (last line) the test prints no RESULT line, so the green run cannot be quoted by its last line → add one. (from: k5, Question 5)
- **could** docs/briefs/m17/tools6/wave2-review-report.md:6 Counts says "must 2" but the Findings list has three must bullets → correct the count.
- **could** tools/brief-check-rules.sh:17 the bare `35` is the Haiku cap; name it once, with its unit, and point driver-kit at it. (from: k2, wave1 review)

## Open questions

1. Is the G9 rule "new tests in a new file" meant to hold? Suggested: accept the existing-file cases the briefs allowed, and say so in the next brief template.
2. Should a superseded STOP row (refused command, then a clean re-run) pass without an owner line? Suggested: no, require an owner line for any STOP row (safest).
3. `refusals guard: MISSING` stays in run.log after a later clean start (run.log appends). Suggested: keep it a FAIL until the batch is re-reviewed (safest).
4. handcommit still SKIPs when run.log says MISSING (k5-report.md:53). Suggested: FAIL.
5. OK refusals wording (k5-report.md:53, verify-batch.sh:168). Suggested: reword, see Findings.
6. --out and --ou are not STOP (k7-report.md:46). Suggested: STOP them too, since git accepts unique prefixes.
7. The `-O` check STOPs any single-dash grep word with O, e.g. `-Oops` (k7-report.md:47). Suggested: keep (fails closed).
8. k9 Question 1: a cap-exact rc 1 note reads "used 30 turns, over its cap of 30". Suggested: reword it to "at its cap of 30 with rc 1".
9. mine.sh skips bash tests (k7-report.md:48, wave3). Correction: `tools/check.sh tools` runs tools/selftest.sh, which runs every tools/tests/*-test.sh (check.sh:62), and run.log:93 shows it ran. Suggested: no change to the gate; drop the "silent regression" concern.
10. The first two combined checks (run.log:21, :42) and the wave2 retry (run.log:41) failed, and their cause is not in the folder. Suggested: check the run-check logs before the next wave.
11. Real limit-kill path: k1's killed row was tested with stub sleeps only. Suggested: watch the first real killed row in the next run.
12. f1 Question 2: run-refusals-test.sh:72 restores the shared refusal-stops.txt by hand. Suggested: a per-case file.

## Numbers against targets

- tools/run-wave.sh 244 lines against the 250 gate (k4, k9): under. Before k9 it was 241 (git show), so k9's "243" is wrong.
- tools/refusals.dart 285 lines against 300: under. Other tool files read: run-stop.sh 180, verify-batch.sh 186, run-refusals.sh 137, check.sh 262, fmt.sh 51.
- Haiku turns in the committed attempts (run.log): 11 to 29 (k9 at 29) against the 35 Haiku rule: under.
- Combined check time: 520 s (wave2 first pass, run.log:63), 523 s (wave3, 21:22:57 to 21:31:40), 1303 s (wave2 second pass with a retry). No target for check time found in the files I could read.
- Job wall times: 2 to 6 min per job (run.log). No target found.
- Tests: run-refusals-test 28 cases pass (f1-report.md:23); fmt-test 14 cases, 2 SKIP (k3-report.md:12).
- Not measured: fmt-test run time, k1 timing (30 s stub sleeps, 120 s SELFTEST_TIMEOUT default), run-wave-refusals4-test run time.

## Could not check

- docs/coding-guidelines.md and docs/review-rules.md: the job's worker extract was used for the rules; I did not open the full files.
- STATUS.md and REVIEW-VERDICTS.md do not exist in the folder; run-findings.md has three lines, all carried.
- wave2-review-report-try1.md is the first try, superseded by wave2-review-report.md (run.log:109); not carried.
- No test or check was run (read-only job). Red and green results are the reports' claims, checked against the code by reading.
- tools/tests/run-wave-lib.sh, tools/run-jobs.sh (usage) and docs/flash-digest.md were not read.
- Symlink behaviour of this machine was not checked (fmt.sh:30, :32).
- The run-check logs behind the three failed combined checks are not in the folder.

## Commit message — a draft

review: tools6 run review, findings for Claude, no code change

Read-only review of the whole tools6 run (3ffdf955..14e57182) against the
coding guidelines and the review rules. Two must findings: two turn-cap
cases and four refusals cases pass on the old code, so they are not
red-first. Seventeen should and thirteen could findings follow, mainly
the brief-check turns hole, the HEAD-only runner guard, the untested
grep -O gate, and reports and headers that no longer match the code.
Only the report is new; no code or test was changed.

## Status row

tools6 run review: done, verdict one fix batch (2 must, 17 should, 13 could). Open: the two must test-first gaps, brief-check non-digit turns, the HEAD-only runner guard, the grep -O gate test, the G9 new-file question.

## Delete

- none
