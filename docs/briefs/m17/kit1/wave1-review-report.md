# Wave 1 review (k3, k4) — report

## Summary

- Verdict: needs Claude
- Counts: must 2, should 7, could 4
- 1. The k4 commit (e7645647) leaves tools/mine.sh red: its own report says the tests step fails on fixture `test/a_test.dart` (no `test(` call) and that the job stopped (k4-report.md:31, :40).
- 2. The new `package:party_host/` branch of the test-imports rule has no test: all cases use relative imports (brief-check-imports.sh:40).
- 3. The worker-cmd rule (k3) FAILs many existing m17 briefs, not only remoteshop1a; k3 checked four batches and reported one (Decisions 1).
- Test runs were not repeated here; the counts above come from the code and the workers' reports.

## Findings

- **must** tools/tests/fixtures/brief-check/test-imports-missing/test/a_test.dart:1 the fixture is a `*_test.dart` with no `test(` call, so tools/mine.sh's tests step fails on it and the k4 commit is red → Claude decides: exclude tools/tests/fixtures from mine.sh's test step, or rename the fixture (outside k4's allow:).
- **must** tools/brief-check-imports.sh:40 the `package:party_host/` branch has no test, so a broken resolve there passes every case → add a case (fixture folder inside the k4 allow: pattern) whose test imports `package:party_host/<p>`, once without and once with the path in read:.
- **should** tools/brief-check-imports.sh:27 read_of's `(note)` and `:<from>-<to>` stripping (brief-check-imports.sh:28) has no test → add a fixture whose read: line carries both forms, and assert the import passes.
- **should** tools/brief-check-imports.sh:46 read: matches exactly (`grep -qxF`), while allow: accepts a folder; `read: lib/` therefore FAILs a test that imports `lib/a.dart` → accept a folder entry the way allow_covers does, or state in the k4 report that read: is file-only.
- **should** tools/brief-check-workers.sh:6 the header line is over 120 columns, though k3-report.md:14 says the header was re-wrapped under 120 → re-wrap the line.
- **should** tools/brief-check.sh:13 the rule list in the header has no `test-imports` line, and brief-check.sh:26-27 (the worker line) does not list `dart run` or `dart format` → add one line for test-imports and add the dart commands to the worker line.
- **should** tools/brief-check-workers.sh:9 the header still says `FAIL worker <job>`, but a dart hit prints `FAIL worker-cmd <job>` → name worker-cmd on that line.
- **should** docs/briefs/m17/kit1/k3-report.md:54 the corpus line refs are the do: numbers, not file lines: the file lines are `remoteshop1a/f1.md:13`, `f2.md:11`, `f3.md:12` (the report gives :4, :2, :3); and k3-report.md:58 says `r1.md:4` has `dart run`, but r1.md:13 says `Run dart analyze` and has no dart run/format → correct both lines.
- **should** docs/briefs/m17/kit1/k4-report.md:30 says "four `HIT` lines" and then names three files → state the real count, or list the fourth.
- **could** tools/brief-check-workers.sh:48 `${text:0:120}` is a bare 120 → a named constant with its reason, or leave it with the existing brief wording noted.
- **could** tools/brief-check-imports.sh:37 only single-quoted imports are read, so `import "../lib/a.dart";` is skipped silently → extend the sed to double quotes, or say in the header that only single quotes are checked.
- **could** tools/brief-check-imports.sh:34 an allow: folder that holds `*_test.dart` files (e.g. `test/`) is not checked, because only entries ending `_test.dart` are picked → state it in the header or check the folder's files.
- **could** tools/tests/brief-check-workers-test.sh:2 the header says every hit is `FAIL worker <job>` and lists the banned words without dart run/format → update the header to match.

## Decisions to confirm

1. The worker-cmd rule (brief-check-workers.sh:15, dart run/format, case-insensitive) now FAILs existing briefs outside the four batches k3 checked: for example docs/briefs/m17/board3m/g3h.md:13, docs/briefs/m17/map3/g1.md:13 and docs/briefs/m17/night2a/f1.md:14 say "Run dart format" or "dart analyze and dart format". Any batch that repeats this wording will FAIL brief-check. Confirm the owner wants that, or reword the rule to the Dart commands only with a workers' run.
2. The k4 fixture tests (test/a_test.dart) are real `*_test.dart` files that mine.sh runs; choosing between a mine.sh exclusion and a rename is Claude's call (must, finding 1).
3. Dart hits print `worker-cmd` and other hits keep `worker` (k3 Question 2). The brief allowed this split; the owner should confirm.
4. Fixture briefs carry `tests-first: exempt fixture` (k4-report.md:14). Reasonable, but it is a choice made in the job.
5. read: is matched by file, not folder (brief-check-imports.sh:46); the brief's wording "a read: entry" allows either reading.

## Could not check

- Test runs were not repeated: the pass counts (k3 green run, k4 `RESULT: ok: 12 case(s) passed`) are the workers' claims, not reproduced.
- docs/briefs/m17/kit1/run-findings.md does not exist in this worktree (Read: "File does not exist"), so there are no run-findings entries to check.
- docs/coding-guidelines.md and docs/review-rules.md: the standing extract was used; the full files were not read. Review-rules part A items 1-6 are shell-tool work with no host, state or look; the k4 report's own self-check says the same.
- tools/brief-check.sh line count (317 claimed in k4-report.md:34) was not counted.
- The k3 claim that real_ k1/k2/k6 and the corpus end in `corpus: done` was not reproduced.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

Wave 1 review: record findings only, no code changed

Read-only review of the k3 and k4 commits (brief-check worker-cmd
and test-imports rules) against their briefs, the coding guidelines
and the review rules. The findings are in
docs/briefs/m17/kit1/wave1-review-report.md; no tool, test or brief
was changed. Main points: the k4 commit leaves tools/mine.sh red on
its fixture test, the test-imports package: branch has no test, and
the worker-cmd rule now FAILs briefs outside the four batches k3 checked.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

wave1 review (k3 k4): report written, verdict needs Claude (2 must, 7 should, 4 could); open: mine.sh red on the k4 fixture test, package: import untested, worker-cmd hits m17 briefs beyond the four k3 checked.

## Delete

- none
