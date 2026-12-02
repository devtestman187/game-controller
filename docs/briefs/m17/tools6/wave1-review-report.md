# tools6 wave1 review (k2 k3 k4): report

## Summary

- Verdict: **small fixes**
- Counts: must 0 · should 5 · could 3
- Read: `git diff 82201b59..f82926cc` (10 files), k2/k3/k4 briefs and reports, tools/brief-check.sh `field`, docs grep. No tests run (read-only review).
- Top 3:
  1. tools/brief-check-rules.sh:17: a non-numeric `turns:` (`about 50`) passes a Haiku brief silently.
  2. docs/driver-kit.md:37: still tells Haiku briefs to use turns 45 and 60, which the new rule FAILs.
  3. tools/run-wave.sh:190: the refusals guard checks HEAD only, so a commit that deletes the guard turns it off silently.

## Findings

- **should** tools/brief-check-rules.sh:17 a `turns:` value that is not a plain integer (`about 50`, `36 turns`) makes `[ ... -gt 35 ]` error, which `2> /dev/null` hides, so the Haiku FAIL is skipped and the brief passes → FAIL any non-digit value (e.g. `case $t in ''|*[!0-9]*)`) and add a case for `turns: about 50`.
- **should** docs/driver-kit.md:37 says a Haiku brief may have `turns:` 60 (new test file plus edits) or 45 (tools job with a new script), which the new rule now FAILs → correct the sizes line to Haiku 35 max and say to split above that (Claude to decide the wording).
- **should** tools/run-wave.sh:190 the guard reads `HEAD:tools/run-refusals.sh` only, so a commit that deletes the file and the working copy gives DONE with no guard line (the fixture in run-wave-refusals4-test.sh:52 does exactly this) → Claude to decide: also stop on a file deleted from history (`git log --all -- tools/run-refusals.sh`), or state the limit in the comment at :19.
- **should** tools/fmt.sh:30 and :32 (the symlink refusal and the outside-by-symlink check) have no live test: fmt-test.sh:60-68 prints SKIP, so the green run of 12 PASS + 2 SKIP does not exercise them → run those two cases on a machine with real symlinks (or a junction case) before relying on them; the k3 report already says this.
- **should** tools/tests/brief-check-rules-test.sh:33 there is no case for a brief with no model line and `turns: 36`, though the rule says no model line counts as haiku; narrowing the `'' | haiku)` branch would still pass all 12 cases → add `case_ turns-no-model-36-fails 1 'FAIL turns j' '' 'turns: 36' '1 Add a field'`.
- **could** tools/tests/run-wave-refusals4-test.sh:56 the name "a repo that never tracked run-refusals.sh" is wrong for case 2, which commits the file and then removes it with `git rm` (line 52) → rename to "not tracked at HEAD".
- **could** docs/briefs/m17/tools6/k3-report.md:39 says "only the four allowed files changed", but k3's allow: lists three → correct the count to three.
- **could** docs/briefs/m17/tools6/k4-report.md:25 the k4 brief (item 5) and the k2 brief (item 6) both ask for the seconds of each run; k4-report.md gives none and k2-report.md:22 says "not measured" → state the seconds, or say why they were not taken.

## Decisions to confirm

- tools/run-wave.sh:190: "fixtures that never had it" is implemented as "HEAD lacks it"; a deletion commit disables the guard without a line in run.log. Confirm this is accepted (see the should finding above).
- tools/fmt.sh:13: the refusal line quotes the argument (`'<arg>'`), while the brief wrote `<arg>` bare. The quotes make an empty argument visible; the tests match on them.
- tools/run-wave.sh:19-20: the comment is two lines, not one; net growth is +6 lines (234 → 240), not +5 as the brief set. Still under the 250 gate; disclosed by k4.
- tools/tests/run-wave-refusals4-test.sh:17: `unset WORKER MAX_JOBS` is copied from refusals3; the brief did not ask for it. Harmless.
- tools/tests/run-wave-refusals4-test.sh:48-56 case 2 passes on the old code by design (the brief names it as the control). It is not a new-behaviour test, so the must rule is not applied; listed so Claude can confirm.
- k2 question 2 (`model: opus` with `turns: 50` gets only the model FAIL): consistent with the brief's "Haiku or empty" scope; confirm.

## Could not check

- docs/coding-guidelines.md and docs/review-rules.md were not opened in full; the rules extract in the job setup was used. docs/briefs/m17/tools6/run-findings.md does not exist (not in the folder listing).
- tools/tests/run-wave-lib.sh helpers (`fixture`, `run_jobs`, `last_line`, `done_has`, `logged`) were not read, so cases 1 and 2 are judged by their names and by the red/green results quoted in k4-report.md, not by reading the fixture.
- Whether the wave_wait guard (run-wave.sh:189-193) runs before any job's refusals are judged, and what happens to a started job when run-refusals.sh is missing.
- Whether `git cat-file` at run-wave.sh:190 always runs in the repo that owns `$dir` (it uses the current directory).
- No test was run; the symlink behaviour of this machine was not checked.

## Commit message — a draft

docs: review of the wave1 jobs tools6 k2 k3 k4

Review only: no code changed. Findings for Claude to act on: a non-numeric
turns value passes brief-check silently; docs/driver-kit.md still allows
Haiku turns above 35; the runner guard checks HEAD only; the fmt.sh symlink
refusals and a Haiku no-model-line turns case have no live test; three
report and test-name corrections.

## Status row

tools6 wave1 review (k2 k3 k4): done, verdict small fixes (0 must, 5 should, 3 could). Open: brief-check non-number turns, driver-kit.md:37 Haiku sizes, runner guard HEAD-only, untested fmt.sh symlink cases, no-model turns test.

## Delete

- none
