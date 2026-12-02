# Wave 17 review (f4): tune5 f4, all-broke simulator path

## Summary

small fixes
Counts: must 0 · should 4 · could 2
1. The f4 report does not show the sim-test.sh run or the quoted FAIL line that the f4 brief asked for (brief items 3 and 5).
2. The new check at tools/sim/arrival_test.dart:305 is about 128 columns, past the 120-column rule.
3. The f4 report has no Summary block, no part-A self-check lines, and no "tests-first: exempt" line.

## Findings

- **should** tools/sim/arrival_test.dart:305 The check name is about 128 columns, past the 120-column rule; tools/fmt.sh does not split strings → shorten the name to fit 120 columns, then confirm with Grep `.{121,}` on the file (it currently matches line 305).
- **should** docs/briefs/m17/tune5/f4-report.md:19 The brief's item 3 (run `dart analyze`, `bash tools/fmt.sh tools/sim` and `bash tools/tests/sim-test.sh`, and report the red and pass lines) is not done; the report runs `tools/mine.sh` instead and says so → run `tools/tests/sim-test.sh` and quote its PASS line for the new check, or record in the report that the brief's rule was overridden and why.
- **should** docs/briefs/m17/tune5/f4-report.md:18 The brief's item 5 asks for the FAIL line of the flipped-expectation self-check; the report gives only the exit code and says `mine.sh` hid the line → quote the FAIL line from a run that shows it (for example, a run of the file's test with its output tailed), then restore the expectation and say so.
- **should** docs/briefs/m17/tune5/f4-report.md:1 The report has no Summary block in its first 40 lines (run-findings.md lists this for f4), no part-A self-check lines, and no "tests-first: exempt <reason>" line for the new check, which passes on the unchanged simulator → add a Summary block at the top, the part-A lines (each one line, "not affected" where it applies), and the exemption line (the simulator's all-broke path is already correct on the base).
- **could** tools/sim/arrival_test.dart:287 `main()` runs from line 77 to the end of the file (335 lines), and this job adds 24 more lines to it; a later clean-up would move section (iii) into a named helper, as `brokeShapeOk` already is → leave for the code-health list; no change needed now.
- **could** tools/sim/arrival_test.dart:304 The check joins two assertions (every player broke at every stop, and `brokeShapeOk` refuses the night) with `&&`, so a failure does not say which one broke → split into two `check` calls with their own names.

## Decisions to confirm

- The all-broke path uses a tile price of 100 Bolts (`unreachableTileCost`, arrival_test.dart:25), passed through `cityRulesWith` so that `SimRules.forNight` keeps it for 4 players. I checked the forwarding in sim_rules.dart:102-112 and rules.dart:138-144 (`players >= largeNightFrom` picks the small-night price, and the small-night price is set to 100 too). The brief allowed lowering the price, and the worker did not need to.
- The worker ran `tools/mine.sh` in place of `tools/tests/sim-test.sh`, which the brief asked for. The f4 report gives the reason (the job's rules say `mine.sh` only). Claude should decide which rule wins for this kind of job.
- The new check passes on the unchanged simulator. The brief marks it "tests-first: exempt", since it pins behaviour that is already correct. The review brief reads a test that passes on the old code as a `must`, so this exemption needs Claude's confirmation.

## Could not check

- The run results (`mine.sh` OK lines, "300 seeds, every player broke at every stop") are not in any file I can read, so I did not recompute them.
- The FAIL line of the flipped self-check exists in no file I can read.
- `docs/coding-guidelines.md`: not read in full; I checked against the worker extract (size, columns, names) instead.
- `dart analyze`: not run (this job is read-only, and the review brief lists no check to run).
- Removed import `tools/sim/run_sim_v5_test.dart:9`: checked by Grep for the eight top-level names in `tools/sim/sim_report.dart`; none is used in `run_sim_v5_test.dart`. Verified.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

none: this review changes no code and makes no commit. The only file changed is this report.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 wave17 review (f4): reviewed f4 against its brief and the guidelines: 0 must, 4 should, 2 could; open: shorten the 128-column check name, quote the sim-test.sh and FAIL lines, add the Summary, self-check and exemption lines to the f4 report.

## Delete

- none
