owner: wave1 git ls-tree refusal accepted as a refused read (recorded, not a stop); the worker's git show --summary was a workaround and is recorded as a breach; if wave-1 REVIEW.md relied on it, that part is re-derived without it.
owner: f1 killed row — the worker stopped on its pre-Q36 120 s brief line; accepted, result applied by Q37 A.
owner: wave4 git check-ignore refusal accepted as a refused read (recorded, not a stop); its item stays 'not read'.

# rec1 report

## Runner

- Runner starts: 12 (restarts 11).
- STOPPED lines: 9, of them 3 pauses.
- HAND-FIX-EVENT: 1 (f1, apply-job.sh, Q37/Q38; run-base-test.sh copied whole once, Q38).
- Batch jobs: 10, all haiku; ladder level 1; Sonnet 0.
- First start 10:13:51; last log line before r1 15:54:31 (wall about 5 h 40 min).

## Jobs (turns/min, result)

- c1 13/3 · c2 21/5 · c3 47/8 (over cap 35, accepted) · c4 20/1 · c5 20/1
- f1 killed as hung, result applied by hand (class brief/gate)
- f2 19/7 · f3 39/4 (over cap 35, accepted) · f4 22/2 · f5 11/1

Result 0 for every job except f1 (applied by hand).

## Failures

- c3-c5 combined check (missing fixture stubs): class brief.
- f1: class brief/gate.
- report: class brief (name clash). A first report job, `report`, was parked (result 4, 11 turns, 1 min). Its brief name report.md was the same file as REPORT.md on this case-insensitive checkout (driver fault). report.md was removed (753024d0) and REPORT.md restored from the owner-line backup (Q47).

## Reviews

- Findings: wave1 6, wave2 7, wave3 6, wave4 10, wave5 2, wave6 2, wave7 2.
- Run review 5 must: all fixed (f3, f4, f5); each proven on the old code, see HANDBACK.md.
- Run review 7 should, 8 could; minors on docs/code-health.md.

## Refusals (REFUSALS.md)

- wave1 and wave4 review reads (STOP rows, owner lines above).
- f1 killed row (owner line above).

## Checks

- Full selftest: 70/70 PASS, 601 s, at 1ca541f5.
- check.sh: added by batch-close (full check line in run.log).
- dart analyze: no Dart files in this job, so dart analyze has nothing to check.
- Fixed, unverified: none (tools only).

## Other

- Proposed lessons: 0.
- Costs: not in this file (owner rule: dollar costs only in usage-review/).

## Improvement analysis (proposals only)

1. Check job names against top-level file names case-insensitively before a start; the report job clashed with REPORT.md on NTFS.
2. Check every brief's time cap against the committed selftest limits before a start; f1's 120 s line predated Q36 (run-stops 420 s).
3. Grep tools/tests for fixture builders that write a commit-job.sh stub without a commit-record.sh stub before writing a brief; this caught the c3-c5 and f2 misses late.
4. Narrow CHURN_REGEX in tools/churn.sh so it no longer matches tools/tests/run-base-test.sh; it dropped f1's change in the apply dry run.
5. Put git ls-tree and git check-ignore on the review worker's read allow list, so reviews do not stop on refused reads.

no background command of mine is still running
owner: 5fa734dd driver commit of f1.md and tools/commit-record.sh mode 100644 => 100755, approved in Q34 A
