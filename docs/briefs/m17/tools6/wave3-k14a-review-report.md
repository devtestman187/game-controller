# wave3 k14a, fx2, fx3: review report

## Summary

- Verdict: small fixes.
- Counts: must 0, should 3, could 2.
- Most important:
  1. tools/refusals.dart:1 — the header still says COUNTED means "routine, inside the job's worktree"; k14a changed that.
  2. tools/verify-batch.sh:171 — with run.log MISSING and no hand commit, handcommit prints OK, not FAIL as fx2's brief reads.
  3. docs/briefs/m17/tools6/k14a-report.md:25 — refusals-test.sh is not confirmed green; only its last 30 lines were seen.
- Checked and true: the refusals-read cases match the brief; expected-syn-stop.txt lines 50-53 are Read, Read, Glob, Grep
  (syn-stop.json tool_name positions 50-53); k1.json has no Read/Glob/Grep denial, so its unchanged row holds; the cut in
  run-stop.sh gives 29 quoted lines and "(+2 more)" for 31 FAIL lines; verify-batch-test.sh has 38 case lines (cases=38 is right);
  toolPathCountsAsRoutine has no caller left and its helpers are still used by refusals_parse.dart.

## Findings

- **should** tools/refusals.dart:1 The header says COUNTED means "routine, inside the job's worktree", which is no longer true for a refused Read, Glob or Grep on any path → reword lines 1-2 to say a refused Read, Glob or Grep is COUNTED for any path, and STOP is kept for other tools and for a non-string path.
- **should** tools/verify-batch.sh:171 With run.log MISSING and no hand commit, the handcommit line prints `OK handcommit: 0 commit(s)`; fx2's brief (step 4) says handcommit FAILs when MISSING → make MISSING FAIL the handcommit line as the brief reads, or keep the OK and have the owner confirm it (see Decisions).
- **should** docs/briefs/m17/tools6/k14a-report.md:25 The report says refusals-test.sh is green only in its last 30 lines and that its fixture rows were not seen, so the brief's step 6 (green) is not shown → run `tools/mine.sh` (it shows failures only) and quote any FAIL line in the report.
- **could** tools/tests/refusals-read-test.sh:37 `read-no-path` and `read-path-not-string` (line 44) pass on the old code, but unlike fx3's guards they are not labelled as regression guards → add a comment `# Regression guard: passes on the old code.` above line 37.
- **could** tools/verify-batch.sh:171 The `if` line is about 170 columns, far past the 120 the Dart code uses; it is the longest line this wave added → split it after `&&` onto a second line.

## Decisions to confirm

- fx2, tools/verify-batch.sh:171 — MISSING with no hand commit gives `OK handcommit: 0 commit(s)`. The worker chose this and lists it as its question 1. The brief's literal wording is FAIL. Owner or Claude to pick one.
- fx3, tools/tests/run-stops-test.sh — the script ran past the 120 s limit in the foreground. The worker stopped, as the brief says, and a background run reported 28 PASS. That result is not checked here. Owner to decide the limit or split the script.
- k14a, tools/refusals_files.dart — `toolPathCountsAsRoutine` deleted. The brief allowed this; I confirmed by Grep that nothing else calls it.
- k14a, tools/refusals.dart:173 — a non-string path stays STOP, as the brief says. Kept.

## Could not check

- not read: docs/coding-guidelines.md and docs/review-rules.md in full; I used the rule extract given to me.
- not run: none of the test scripts. The red and green results are the workers' claims, quoted from their reports; I did not re-run them.
- not re-counted: the k2, k5 and k6 rows of expected.tsv against their JSON logs (only k1 and syn-stop were checked).
- not read: tools/run-turn-cap.sh, so the comment "at the cap with another result is not over the cap" (tools/tests/run-turn-cap-test.sh:62-66) is not checked against the script.
- not read: the background output of run-stops-test (task bxw0xwme5).
- run-findings.md has no entries for k14a, fx2 or fx3, so it adds no findings.

## Commit message — a draft

review: wave3 k14a, fx2, fx3 (report only)

- Reviewed the three wave3 jobs against their briefs and the guidelines.
- Found 0 must, 3 should, 2 could; details in the report.
- No code or document changed; only the review report was written.

## Status row

wave3 k14a/fx2/fx3 reviewed: small fixes (0 must, 3 should, 2 could); open: refusals.dart:1 header, verify-batch.sh:171 MISSING handcommit decision, refusals-test.sh green not shown, run-stops-test over its 120 s limit (owner).

## Delete

- none
