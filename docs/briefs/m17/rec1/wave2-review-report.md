# Review of wave 2 (c2): commit-record path rules

## Summary

- Verdict: small fixes
- Counts: 2 must, 3 should, 2 could
- Top 3:
  1. The two accepted cases in the new test (ride-along, tracked deleted) also pass on the c1 core, so they guard nothing new (tools/tests/commit-record-paths-test.sh:139, :147).
  2. No test for the "at least one batch path" rule, nor for STATUS.md / flash-lessons.md accepted alone.
  3. The script header still says "no -f" and names c1, but c2 adds `git add -f` (tools/commit-record.sh:3, :2).

## Findings

- **must** tools/tests/commit-record-paths-test.sh:139 The ride-along case (batch file + docs/code-health.md) passes on the c1 core, which also accepts a changed named file, so it does not test the new rules → Keep it as a regression guard and add a refusal case that fails on c1: `docs/code-health.md` alone must be refused with "at least one path under", since c1 would commit it.
- **must** tools/tests/commit-record-paths-test.sh:147 The tracked-deleted accept case passes on the c1 core (`git add` of a deleted file stages the removal, and c1's staged-list check matches), so it does not test a new behaviour → Name it in its comment as a keep-working guard (preserved behaviour, not new), or add a case that is new and fails on c1, e.g. a deleted path that was never tracked must be refused with "does not exist".
- **should** tools/commit-record.sh:3 The header says "no -A, no -f", but line 75 runs `git add -f` for run.log → Reword to say the only force-add is run.log directly in the batch folder (line 75).
- **should** tools/commit-record.sh:2 The header still says "m17 rec1 c1" and line 7 shows only `docs/briefs/m17/<batch>/<path>` as usage; the three named files and the path rules are not documented in the script → Name the three files and the rules in the header comment, and drop "c1".
- **should** tools/tests/commit-record-paths-test.sh:139 No accepted test for STATUS.md or docs/flash-lessons.md alone, so the exact named-file set is only tested with code-health.md → Add one accepted case for each named file with a batch file (or alone with a batch file) and check the commit holds exactly those paths.
- **could** docs/briefs/m17/rec1/c2-report.md:54 The self-check says "the five files listed in the brief's allow line", but c2.md:13 lists four → Change "five" to "four".
- **could** docs/briefs/m17/rec1/c2-report.md:20 The extra refusals list does not name the empty-segment refusal (`//`, tools/commit-record.sh:53, test line 102) → Add it to the extra-cases decision.

## Decisions to confirm

- tools/commit-record.sh:53: the empty-segment (`//`) refusal is not in the brief; it is safe and tested at test line 102, but it is a rule the brief did not ask for.
- tools/commit-record.sh:42: the unchanged check uses `--ignored` for every path, not only run.log. Equivalent here (ignored non-run.log paths are refused at line 40 first), but it is a change from the brief's wording.
- tools/run-jobs.sh:190 still runs `git add -A -f` in save(); c2 leaves it, so the runner still force-adds ignored files. Owner/Claude to confirm that this is the planned next job.

## Could not check

- The red run: the report quotes one FAIL line (docs/briefs/m17/rec1/c2-report.md:32-34) and the 8 of 36 count; the full red output is not in the report.
- I did not run any test (read-only job). The results 36 of 36, 19 of 19 and the mine.sh line are taken from the report, not verified.
- Symlink cases: skipped on this machine (report line 46); their behaviour is not judged.
- not read: docs/coding-guidelines.md (checked the job against the worker extract's rules only); docs/briefs/templates/COMMON.md.
- docs/briefs/m17/rec1/run-findings.md has only the wave-1 refusal note; no entry about c2 exists, so no "passes on old code" finding comes from it.

## Commit message — a draft

Not applicable: this is a review report; no code is changed.

## Status row

wave2 review (c2): done, 2 must, 3 should, 2 could; open: the two accepted cases need a must fix (test line 139, 147), header and report line fixes, the at-least-one-batch test.

## Delete

- none
