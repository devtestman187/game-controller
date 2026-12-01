## Summary

Verdict: small fixes
Counts: must 0, should 2, could 4
1. `fixture` returns 2 on a failed copy instead of exiting, and its three callers ignore it: a case can PASS on a missing repo (run-wave-lib.sh:134, run-wave-test.sh:37, :69, :79).
2. `wave_init` is 69 lines against the ~40-line guideline (run-wave-lib.sh:16-84).
3. The new stub branches (`refuse:` JSON unescaped; stub-rc, leftover, churn-outside, refuse) have no caller in this tree, so no PASS line exercises them.

## Findings

- **should** tools/tests/run-wave-lib.sh:134 `fixture` returns 2 when `cp -r` fails, but its callers (run-wave-test.sh:37, :69, :79) carry on into `run_jobs` in a folder that does not exist; a case whose checks are all "not logged" or "not done" can PASS → restore `|| exit 2` as the old script had, or make the failure print a FAIL the case sees (see Decisions).
- **should** tools/tests/run-wave-lib.sh:16 `wave_init` runs from line 16 to line 84 (69 lines), above the ~40-line guideline → move the flash stub writer (lines 45-80) into its own `flash_stub` function, and the dart and sleep stubs (lines 26-44) into a `tool_stubs` function that `wave_init` calls.
- **could** tools/tests/run-wave-lib.sh:76 the `refuse:` text goes into the JSON `permission_denials` string unescaped, so a command containing `"` or `\` writes an invalid worker log → escape it, or say in the comment at lines 48-49 that `refuse:` takes a plain command.
- **could** tools/tests/run-wave-lib.sh:61-78 the `stub-rc:`, `leftover:`, `churn-outside:` and `refuse:` branches have no caller in run-wave-test.sh, so nothing in this job exercises them → state in g2c-report.md that they are unexercised until a later case uses them.
- **could** tools/tests/run-wave-lib.sh:145 `timeout -k 5 90` puts two bare numbers in a function → name them (`runJobsCeilingS=90`, `killGraceS=5`) near the top of the lib, with the reason in the comment.
- **could** tools/tests/run-wave-lib.sh:114 the conditional copy of `tools/run-refusals.sh` is per the brief's fallback, but `tools/run-wave.sh` does not reference that file (grep found no match), so the copy has no reader in this tree → keep it, and say so in the report's departures.
- **could** docs/briefs/m17/guards1/g2c-report.md:31 says the one hunk "ends at old line 140"; the header `@@ -27,117 +27,9 @@` covers old lines 27-143 → correct the number to 143.

## Decisions to confirm

- `fixture` uses `return 2`, not `exit 2` as before (report Question 1). The brief says the lib calls no exit, but the callers do not check the status, so the failure is silent (finding 1). Owner or Claude should choose: keep `exit 2` in `fixture` (the one exception, named in the lib header), or add a check to the callers (which changes case bodies, forbidden by this brief).
- The flash stub now prints `---- flash: worker exit ..., log ...` (run-wave-lib.sh:78) on every job run. That is the format `tools/flash.sh:554` writes and `tools/run-refusals.sh:10` parses, so it is right; but it is new output for the old cases, and their `last_line` checks are not traced (see Could not check).
- The brief said g2a adds `tools/run-refusals.sh`; in this tree it exists (from g2a's wave-5 commit). The conditional copy is kept; see finding about line 114.

## Could not check

- Tests were not run (read-only job). The PASS and RESULT lines are the worker's claim (g2c-report.md:36-58). The worker ran `run-wave-test` with a `grep -v "^warning"` filter, not the brief's `| tail -n 20` form (g2c-report.md:92-93), and the run-wire-test FAIL names other than one were not printed.
- run-wire-test 5 of 12 FAIL: g2-try2-report.md:139 says `run-wire-lib.sh` (outside this job's allow) does not unset `WORKER`. Whether the failure predates this wave is not known; there is no run on 039fc63d.
- Whether the new echo line changes any old case's `last_line` result: not traced through the runner.
- run-findings.md has one line, about g3; it has no entry about g2c.
- Verified: `tools/tests/run-wave-test.sh` is identical at 039fc63d and df02bc9 (empty diff); the df02bc9..7b58825 diff has one hunk, and the case bodies (everything after old line 143) are unchanged.
