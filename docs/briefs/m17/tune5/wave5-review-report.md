# Review of wave5 (t2a): tune5 sim strategies

## Summary

needs Claude
Counts: must 1 · should 11 · could 1
1. t2a-report.md:7 and :63-64 say the stop_app.dart wiring is not done and check (g) fails, but brief line 15 allows that file and commit 1f4376c7 wires it; the report's Blocked section, self-check line 5, commit message and Status row are wrong.
2. tools/sim/strategies.dart:53 chooseStopStrategy takes seven parameters (rule: at most five); the worker kept the brief's signature and asked.
3. tools/sim/night_sim.dart:35 and tools/sim/stop_app.dart:56 index `strategies[player]` with no length check, so a list shorter than the profiles throws a RangeError mid-night.

## Findings

- **must** docs/briefs/m17/tune5/t2a-report.md:63 The report says stop_app.dart is "not in allow" and the wiring is blocked, but brief line 15 lists it and commit 1f4376c7 contains the wiring (stop_app.dart:43-63) → rewrite Blocked, Questions 1, Hand-over, self-check line 5, the commit message (lines 81-89) and the Status row (line 93) to say the wiring is in; re-run sim-test and report the real result of check (g) and of the (f) check, which no longer passes trivially.
- **should** tools/sim/stop_app.dart:9 The new sentence about [strategies] makes this doc line about 250 columns, over the 120-column rule → reflow the paragraph to 120 columns.
- **should** tools/sim/night_sim.dart:33 The [strategies] sentence in the NightConfig doc makes this line over 120 columns → wrap it onto the next line.
- **should** tools/sim/strategies.dart:22 The doc line for strategyMixNames is over 120 columns → wrap it.
- **should** tools/sim/strategies.dart:50 The doc line for chooseStopStrategy is over 120 columns → wrap it.
- **should** tools/sim/strategies_test.dart:2 The header comment is over 120 columns → wrap it.
- **should** tools/sim/strategies_test.dart:124 The expected seat2 list is one literal over 120 columns (same for :128, seat3) → split the literal across lines, or name the expected list in a const.
- **should** tools/sim/stop_app.dart:13 stopApp now has 10 named parameters, over the five-parameter rule (9 before this wave) → group bolts, tiles, gated and ids into a value object; this is a design call, so Claude decides whether it waits for a later job.
- **should** tools/sim/stop_app.dart:49 The stopApp body is about 64 lines, over the 40-line rule, and the wave added about 16 of them → move the choice block (lines 49-63) into a named helper.
- **should** tools/sim/strategies.dart:53 chooseStopStrategy has seven parameters (rule: five, then a value object); the brief fixed the signature, which the guidelines say to report rather than pick → Claude decides between a value object and the brief's signature (see Decisions).
- **should** tools/sim/night_sim.dart:35 NightConfig accepts a `strategies` list of any length; stop_app.dart:56 then indexes it by seat, so a short list throws a RangeError in the middle of a night → add `assert(strategies == null || strategies.length == profiles.length)` in the constructor (const constructors allow it).
- **should** tools/sim/night_sim.dart:1 night_sim.dart is 438 lines, past the 400-line hard limit, and this wave added to it (the diff touches 10 lines) → split the stop code out along its seam in the next job; not for this job.
- **could** tools/sim/strategies_test.dart:172 The brief's item (c) asks that saveFirst "builds the maximum" once it holds a full Build; the test checks only the choice, not the Bolts or tiles after the build → add an assertion on the tiles bought at bolts = buildCap × tileCost, or record it as covered by the existing stop_app tests.

## Decisions to confirm

- tools/sim/strategies.dart:68 saveFirst saves while bolts are below buildCap × tileCost even when fewer tiles are left, so a player near the end of the road saves toward a full Build it cannot use in full; the brief's wording was followed, so the owner confirms.
- tools/sim/strategies.dart:53 The seven-parameter signature kept as the brief fixes it; this conflicts with guideline §3, so Claude decides.
- tools/sim/stop_app.dart:23 and night_sim.dart:35 The 1f4376c7 commit edited stop_app.dart, which the t2a report does not list; the brief's 4b added it, so Claude confirms that edit is the one wanted.
- tools/sim/strategies.dart:42 strategiesFor throws ArgumentError on an unknown mix name; the brief does not ask for it, but it is a sensible guard, so Claude confirms it.
- The tests-first red run was a compile failure (t2a-report.md:24-26), not a behaviour failure; the exemption covers it, and checks (f) and (g) cannot fail on old code because the old stopApp has no strategies parameter.

## Could not check

- `bash tools/tests/sim-test.sh` and `tools/mine.sh` were not run (review is read-only), so the pass or fail of check (g) on commit 1f4376c7 is unknown; the report's FAIL predates the wiring.
- `dart analyze tools/sim` on the committed files was not run.
- The line-length findings come from a grep of the files (lines over 120 characters), not from dart format output.
- Whether saveFirst really holds more Bolts after stop 1 (check g) is not judged; simulateNight was not read beyond the diff.
- No "passes on old code" entries for this job exist in run-findings.md (the file has two lines, neither about tune5 t2a).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

Not applicable: this is a review; no commit is made.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 wave5 review (t2a): done, verdict needs Claude; open: 1 must (t2a report says stop_app wiring is blocked, the commit has it), 11 should, 1 could.

## Delete

- none
