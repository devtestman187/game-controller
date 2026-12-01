# g2d1 report: refusals guard, part 1 (runner wiring and cases 1 to 4)

## Summary

- Tests first: `tools/tests/run-wave-refusals-test.sh` written with the helpers (`brief`, `stop_text`, `row_has`) and cases 1 to 4 (diff 199-253), then run before the wiring.
- Wiring: the evidence hunks of `tools/run-jobs.sh` (diff 17-57, five hunks) and `tools/run-wave.sh` (diff 82-107, three hunks).
- Result after wiring: the new test passes 4 of 4; `tools/mine.sh` runs clean.
- Size pins: `tools/run-jobs.sh` 380 lines (limit 380, at the limit); `tools/run-wave.sh` 234 (under 250); `tools/run-steps.sh` 249 (under 250, not touched).
- `tools/verify-batch.sh` and its test are untouched; `run-refusals.sh`, `run-wave-lib.sh`, `run-wave-test.sh`, `run-review.sh`, `driver-kit.md` are untouched.

### Red run before the wiring (tests first)

`bash tools/tests/run-wave-refusals-test.sh 2>&1 | tail -n 400`, the four FAIL lines:

```
FAIL a job with a STOP refusal is parked alone, its sibling is committed, STOP.md names the command (exit 1)
FAIL a job with a COUNTED refusal and result 0 is committed and its counted line is in run.log (exit 0)
FAIL a STOP job with stand-in result 4 and only churn outside is parked, not applied (exit 1)
FAIL a job over its 120-turn cap with result 0 and a STOP refusal is parked, not accepted (exit 1)
RESULT: FAILED: 4 of 4 case(s) failed
```

The first run used `| tail -n 60`, which showed only the last case; the one allowed rerun used `| tail -n 400` to show all four lines.

### Green run after the wiring

```
PASS a job with a STOP refusal is parked alone, its sibling is committed, STOP.md names the command (exit 1)
PASS a job with a COUNTED refusal and result 0 is committed and its counted line is in run.log (exit 0)
PASS a STOP job with stand-in result 4 and only churn outside is parked, not applied (exit 1)
PASS a job over its 120-turn cap with result 0 and a STOP refusal is parked, not accepted (exit 1)
RESULT: ok: 4 case(s) passed
```

`wc -l`: run-jobs.sh 380, run-wave.sh 234, run-steps.sh 249, run-wave-refusals-test.sh 87.

`tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. It checks no shell script or shell test, so the new test was run by hand (above); it is the only check of these shell files in this job.

## Files changed

- `tools/run-jobs.sh` (+4 net, 376 to 380): the five hunks of diff 17-57, in order: `save` adds `REFUSALS.md` to the paths; `refusals_start` after the worker note; `refusals_scan preflight` after the preflight block; the parked-jobs `stop` line gets `refusal_suffix` appended (this one changes a line, not a new one); `refusals_end` after `final_review`.
- `tools/run-wave.sh` (+6, 228 to 234): the source line with its two comment lines (diff 86-88); `refusals_park` in `finished_job` before `job_keeps` (diff 96-97); `leftover_park` before the debug-leftovers `stop` (diff 105).
- `tools/tests/run-wave-refusals-test.sh` (new, 87 lines): the header, the same `unset`, `cd`, `loc`, `tmp`, `trap`, `source` of `run-wave-lib.sh`, `wave_init`, `build_template || exit 2`; `brief`, `stop_text`, `row_has`; cases 1 to 4 with their names and assertions unchanged; the final RESULT block of `run-wave-test.sh`.
- `docs/briefs/m17/guards1/g2d1-report.md` (this file).

## Departures from the evidence hunks

1. Test header: my own wording (the diff has no header); it names the refusals guard and the fixture it shares with `run-wave-test.sh`.
2. Test `unset` comment: the board3c reference in the diff's comment line was dropped, the rest copied.
3. Case numbers: 5 to 8 in the diff become 1 to 4 here, as the brief asks; the case (e) hunk (diff 254 on) was not taken, as the brief asks for cases 1 to 4 only. The comment labels `(a)` to `(d)` are kept.
4. Case headers: the `# 5.` ... `# 8.` lines of the diff became `# 1.` ... `# 4.`.
5. `tools/run-wave.sh` hunk 1: the comment lines are copied as they are; the first one is longer than 120 columns. I did not reflow it, since the brief says copy the hunk lines as they are, and shell files are not dart-formatted.
6. No other edits: the diff's `run-review.sh` hunks and the `run-wave-test.sh` hunks are not in this job and were not made.

## Self-check (review-rules part A, items 1-6)

- Items 1 to 3: the runner's host and phone setups are not touched by this job; the refusals guard runs in the runner only. Covered by cases 1 to 4 (the parked job, the counted job, the churn path, the turn cap).
- Item 4: the files are inside `allow:`.
- Item 5: nothing overstepped; the refused-command cases are the ones named in the brief.
- Item 6: no look or widget is changed.

## Review verdict

- g2d1 matches its evidence hunks: run-jobs 17-57 (five hunks, net +4), run-wave 82-107 (three hunks, net +6), cases 208-253 (as 1-4), helpers 199-206.
- Size pins: run-jobs 380 (at the limit, not over), run-wave 234 (under 250), run-steps 249 (under 250).
- `tools/verify-batch.sh` and `tools/tests/verify-batch-test.sh` (its test) are untouched.
- Verdict: pass, with the departures above.

## Questions

1. `run_jobs` in `tools/tests/run-wave-lib.sh` (the fixture helper, not in this job) still uses `timeout -k 5 30`; the diff raised it to 90 in the test file that uses it. My four cases ran under 30 s. Should the lib take the 90 s value?
2. `tools/run-jobs.sh` is at exactly 380 lines. Any further line in this file breaks the pin, so the next refusals change needs a split first.
3. `tools/mine.sh` reports 0 files for shell changes; a shell-test check for `tools/tests/run-wave-refusals-test.sh` would catch this in the runner's gate.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
guards1 g2d1: runner wiring of the refusals guard and cases 1-4

Adds tools/tests/run-wave-refusals-test.sh (cases 1-4: a STOP job parked
alone, a counted refusal committed, a STOP with churn parked before the
churn rule, a turn-cap job with a STOP parked) and wires tools/run-refusals.sh
into tools/run-jobs.sh (REFUSALS.md saved, start, preflight scan, stop suffix,
end) and tools/run-wave.sh (source, refusals_park, leftover_park).
Red before the wiring (4 of 4 FAIL), green after (4 of 4 PASS).
run-jobs.sh is now 380 lines, at its limit.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

- guards1 g2d1: done — refusals guard wired into run-jobs.sh and run-wave.sh; tests 1-4 in run-wave-refusals-test.sh green (4/4) after red (4/4 FAIL). Open: case (e) (review STOP) is g2d2; run-jobs.sh is at 380 lines, at its limit.

## Delete

- none
