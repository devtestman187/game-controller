# Wave3 review (rec1: f1, f2)

## Summary

Verdict: needs Claude
Counts: must 0 · should 4 · could 2
1. docs/briefs/m17/rec1/f2-report.md:27 says the refusal cases exercise `STUB_RECORD_FAIL=1`; no wave refusal test sets it.
2. docs/briefs/m17/rec1/f1-report.md:33-36 gives no whole-file seconds for four of the five tests the brief named.
3. tools/tests/run-stops-test.sh:75 went into the commit with the job stopped on the 120 s cap (about 240 s); no decision is recorded.
Checked and true: the seven stub bodies are identical and match tools/tests/run-wire-lib.sh:137-140 (apart from the `:-/dev/null` default); every fixture's `chmod +x "$repo"/tools/*.sh` covers the stub; the line counts in both reports match.
Code change is test fixtures only; no Dart, no lib file, no doc other than the two reports.

## Findings

- **should** docs/briefs/m17/rec1/f2-report.md:27 The self-check says the `STUB_RECORD_FAIL=1` refusal path is exercised by the refusal cases; grep finds that variable set only in tools/tests/run-wire-record-test.sh:76, so no wave case reaches it → change the line to say no wave case covers the refusal path, or name the test that does.
- **should** docs/briefs/m17/rec1/f1-report.md:33-36 The brief asked for each green RESULT line with its seconds; the rows for run-gate, run-limits-wire and process3 give per-case times or "not measured" → time each whole file once and fill the Seconds column.
- **should** docs/briefs/m17/rec1/f1-report.md:27 The tests-first rule asked for one quoted red RESULT line per test; run-stops has none, because its red FAIL lines came from a run whose file was edited mid-run → re-run tools/tests/run-stops-test.sh on the pre-change file and quote its RESULT line in the report.
- **should** tools/tests/run-stops-test.sh:75 The file takes about 240 s, over the brief's 120 s limit, and its change is in commit bfe47d2e although the job stopped on that limit → Claude decides: split the file by case group, or raise the limit for this file; no change made here.
- **could** docs/briefs/m17/rec1/f1-report.md:15 It cites the run-stops chmod at line 76; the line is 82 in tools/tests/run-stops-test.sh → correct the reference to :82.
- **could** tools/tests/run-stops-test.sh:75 The new record stub is a heredoc, while the commit-job stub just above (:74) is a printf line → keep as is (it is correct), or align both to one style when the file is next touched.

## Decisions to confirm

- The run-stops-test.sh change is committed though the job stopped on its time cap; Claude should decide split versus limit (finding 4).
- The same four-line stub is copied into seven fixtures (run-wave-lib.sh, run-worker-switch-test.sh and the five f1 files). The brief forbade a shared helper, so this follows the brief; moving it later touches seven files.
- The fixtures log to `${STUB_RECORD_ARGS:-/dev/null}`, while run-wire-lib.sh:138 has no default. The brief asked for the default; any test that wants the record log must set the variable.

## Could not check

- The RESULT lines and seconds of every green run: this review is read-only and I did not run any test. run-findings.md has one line, about wave1 refusals, and nothing on this job.
- The "about 3 s" and per-case seconds in f1-report.md:33-34: not verifiable from the files.
- The run-stops red lines in f1-report.md:27: the file was edited during that run, so I cannot say which version printed them.
- Function lengths of `stubs()` (tools/tests/run-wave-lib.sh) and the fixture builders were not measured against the 40-line rule.
- Commit bfe47d2e was read by `git diff --stat` and `git diff` only; the test scripts' case bodies were not read.

## Commit message — a draft

Review wave3 (rec1 f1, f2): stub fixture findings

Read-only review of the commit-record stub changes in the five f1 and
two f2 test fixtures. Stubs match run-wire-lib.sh and every fixture
has a chmod that covers them. Open: f2-report.md:27 claims a refusal
case that no test runs; f1-report.md lacks whole-file seconds and a
clean red line for run-stops; run-stops-test.sh (about 240 s) is over
the 120 s limit and needs a decision.

## Status row

rec1 wave3 review: done. Open: four should findings (two report corrections, a missing red line and seconds for run-stops, run-stops over the 120 s limit, needs Claude's split-or-limit decision).

## Delete

- none
