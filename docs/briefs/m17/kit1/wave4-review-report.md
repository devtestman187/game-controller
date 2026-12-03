# Wave 4 review (kit1 f1, f2, f3): findings

## Summary

Verdict: needs Claude.
Counts: 6 must, 4 should, 1 could.
1. f3 says it added `test(` calls to five fixtures; none is in the committed files (Grep for `test\(` under tools/tests/fixtures/brief-check finds nothing). Owner items 1-3 and brief items 1-3 are open.
2. f3's new cases 13-15 pass on the unchanged code (17/17 on its first run), so they show no red step; review rule says that is a must.
3. f3's mine.sh account (`test` undefined in five files) does not match the files on disk; the tip's mine.sh state is unverified.
f1 (check.sh count, summary test, driver-kit) checks out: the real folder gives 30 across 11 `*_test.dart` files, as the report says.
f2 (thumb-batch draft) is a valid pointer; the draft is 13 lines, not 14.

## Findings

- **must** tools/tests/fixtures/brief-check/test-imports-missing/test/a_test.dart:4 `main()` has no `test(` call (brief item 1, owner item 3 open; f3-report.md:10 says it was added) → add `  test('a', () {});` after line 4, inside `main()`.
- **must** tools/tests/fixtures/brief-check/test-imports-ok/test/a_test.dart:4 `main()` has no `test(` call, though f3-report.md:10 says it was added → add `  test('a', () {});` after line 4, inside `main()`.
- **must** tools/tests/fixtures/brief-check/test-imports-pkg-missing/test/b_test.dart:4 `void main() {}` has no `test('b', () {});` call (brief item 2; f3-report.md:39 says it follows the owner's item) → put `test('b', () {});` inside `main()`.
- **must** tools/tests/fixtures/brief-check/test-imports-pkg-ok/test/b_test.dart:4 `void main() {}` has no `test('b', () {});` call (brief item 2) → same as above.
- **must** tools/tests/fixtures/brief-check/test-imports-read-forms/test/a_test.dart:4 `main()` has no `test(` call, though brief item 3 says "as test-imports-ok" and f3-report.md:11 says one was added → add `  test('a', () {});` after line 4.
- **must** tools/tests/brief-check-test.sh:154-168 cases 13, 14 and 15 pass on tools/brief-check-imports.sh as it was (the job changed no code; f3-report.md:13-16 says 17 of 17 passed on the first run), so none has a red run, and the review rule makes a test that passes on the old code a must → record a red run for each (remove the `package:party_host/` branch, or the range/note strip in `read_of`, in a scratch copy) and quote the FAIL line, or say in f3-report.md that the three are regression guards only.
- **should** docs/briefs/m17/kit1/f3-report.md:19-22 the mine.sh account (`test` undefined in five fixtures; `Method not found: 'test'`) cannot come from the committed files, which have no `test(` call → re-run tools/mine.sh after the must fixes and replace this account with its real output.
- **should** tools/check.sh:276 the `plays=` line is over 120 columns, and the job made it longer (the new text names three calls) → split the string over two lines, e.g. build the count text in a variable first.
- **should** tools/tests/check-summary-test.sh:91 `count_tail=` is over 120 columns (new text) → split the string across two assignments.
- **should** tools/tests/brief-check-test.sh:157 the `exact 'FAIL test-imports t1: test/b_test.dart imports packages/party_host/lib/b.dart'` line is over 120 columns (new in case 13) → break the `if` over lines as lines 53-56 do.
- **could** docs/briefs/m17/kit1/f2-report.md:10 says the draft is 14 lines with a blank line 14; the file has 13 lines (docs/briefs/m17/kit1/thumb-batch-draft.md:13 is the last) → change the count to 13.

## Decisions to confirm

- f2: the draft's allowance "Short inline reads (20-line sed, script of 30 lines or fewer) are fine" (old draft line 22) is not in the skill, which says only "Run scripts whose output is 30 lines or less yourself" (docs/briefs/m17/kit1/running-thumb-batch-SKILL-draft.md:17). That narrows what a driver may do inline, so it is a behaviour change, not only rationale → Claude to decide whether the skill gets the allowance back (a separate job, not in f2's allow:).
- f2: the skill is only a draft at docs/briefs/m17/kit1/running-thumb-batch-SKILL-draft.md; no `.claude/skills/**` file exists in this worktree (Glob finds none), so the pointer `skills: [running-thumb-batch]` in docs/briefs/m17/kit1/thumb-batch-draft.md:6 resolves to nothing until the skill is installed → confirm the install step and when it happens.
- f2: the owner rationale and kit tags (Nov 21-22, Nov 25, Dec 1, tune4 T1/K1/K5, the process3 figure) are gone from the draft and are not in the skill → Claude to decide whether they stay in the kit; f2-report.md:18-19 lists them.
- f2: f2-report.md:21-22 lists item 5 as a gap, but the skill does hold that sentence (running-thumb-batch-SKILL-draft.md:31); it is not a gap.
- f1: case (a) hard-codes `real=30` (check-summary-test.sh:90); any added or removed systest call fails the test until the literal moves → the worker's Question 1; confirm this maintenance cost.
- f3: the brief said "if all pass at once, say so"; the job did say so, but the brief-check cases then carry no proof of red (Must 6) → Claude to decide if they stay as guards.
- f3: f3-report.md:13 says the job stopped at mine.sh and committed anyway; items 1-3 are open at the tip → Claude to decide whether the fixes go into a new fix job or the job is re-run through the runner.
- f3: whether mine.sh analyses and loads `tools/tests/fixtures/**/*.dart` (f3-report.md:24, Questions 1-3) → owner choice a, b or c from f3-report.md:49-52.

## Could not check

- tools/mine.sh and `dart analyze`: not run (read-only job). The f3 error list cannot be matched to the files on disk; the tip's state is unverified.
- Whether analysis covers `tools/tests/fixtures/**`: the analysis configuration was not located; I did not search further.
- tools/tests/check-summary-test.sh, tools/tests/brief-check-test.sh and tools/brief-check-imports.sh: read, not run; the results above rely on reading and the reports.
- docs/coding-guidelines.md: read §9-11 and the section headings only; §1-8 checked against the diff by the rule extract.
- docs/briefs/m17/kit1/run-findings.md holds one line (k2); no entry about this wave.
- Part A host, pause and combination lines (f1-f3 self-checks) do not apply to shell and document changes; I found no false claim on them.

## Commit message — a draft

Review wave 4 jobs f1 f2 f3: findings in wave4-review-report

Read the diffs of f1, f2 and f3 against their briefs, the guidelines and
the review rules. f3 reports edits to five fixtures that the committed
files do not contain, and its three new cases pass on unchanged code.
f1 and f2 match their briefs. Findings are in the report; no code changed.

## Status row

kit1 wave 4 review: done, verdict needs Claude (6 must, 4 should, 1 could). Open: f3's fixture test( calls and red proof for cases 13-15; f3's mine.sh state unverified; f1's line lengths; f2's line count.

## Delete

- none
