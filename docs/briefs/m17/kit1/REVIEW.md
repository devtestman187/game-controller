## Summary

Verdict: needs Claude's design (two choices: the fixture-test fix, and whether the worker-cmd rule stays as written).
Counts: must 4 · should 11 · could 8 (23 findings; all verified by reading the file at the line given).
Skipped as already verdicted: all 8 wave2 findings (REVIEW-VERDICTS.md). No run.log HAND-FIX lines exist; see the open questions for the three "applied by hand" resumes.
Top five:
1. tools/check.sh:104 prints `Play tests ...: 2`; the systest folder holds 30 calls (28 `systestWidgets(` + 2 `test(`/`testWidgets(`).
2. docs/briefs/m17/kit1/thumb-batch-draft.md:15 still holds the whole protocol (lines 15-52); k6-report.md:12 says it is a pointer.
3. tools/tests/fixtures/brief-check/test-imports-missing/test/a_test.dart:1 has no `test(` call, so tools/mine.sh's tests step is red on the k4 commit.
4. tools/brief-check-imports.sh:41 the `package:party_host/` branch has no test in tools/tests/brief-check-test.sh.
5. tools/sync-agents.sh:64 a failed skill `cp` prints nothing and the script still exits 0.
Questions only the owner can answer: fixture rename or mine.sh exclusion; keep the worker-cmd rule (it FAILs real m17 briefs); count `systestWidgets(` as a play test; dropped job k1 (no reason recorded).
Fix-job sizing: all 23 findings are in tools/ or docs/; none is pinned by controller_app or phone tests (no `phone` tag). Suggested jobs: (a) check.sh + check-summary-test.sh; (b) thumb-batch-draft.md + driver-kit.md + ke-report.md; (c) brief-check-imports.sh + brief-check-test.sh + fixtures; (d) brief-check headers + sync-agents.sh. Must #3 needs Claude's choice first.

## Findings

- **must** docs/briefs/m17/kit1/thumb-batch-draft.md:15 lines 15-52 still hold Steps, Stop and report, Never, Release notes and Report and hand-back, so the protocol is kept twice and k6-report.md:12 is wrong → delete lines 15-52, keep the input line (11) and the required sentence (13) (from: wave3 review; k6) — fixed d945f08f
- **must** tools/check.sh:104 the count pattern `^[[:space:]]*(test|testWidgets)\(` misses the `systestWidgets(` calls, so the summary prints 2 where the folder has 30 → match `(systestWidgets|testWidgets|test)\(` and check that the summary says 30 (from: wave3 review; ka) — fixed 2cf3b6c2
- **must** tools/tests/fixtures/brief-check/test-imports-missing/test/a_test.dart:1 a `*_test.dart` with no `test(` call makes mine.sh's tests step fail (k4-report.md:31) → Claude decides: skip tools/tests/fixtures in mine.sh's test step (keeps the brief's file name), or rename the fixture and change the brief (from: wave1 review; k4) — fixed cd4b8929
- **must** tools/brief-check-imports.sh:41 the `package:party_host/` branch has no test (no `party_host` case in tools/tests/brief-check-test.sh), so a broken resolve there passes every case → add a fixture whose test imports `package:party_host/<p>`, once without and once with that path in read: (from: wave1 review; k4) — fixed e142f8ba
- **should** tools/sync-agents.sh:64 `cp ... && echo` prints nothing when the copy fails and the loop exits 0 → `cp ... || { echo "failed: skills/$skill/$file" >&2; exit 2; }`, as mkdir does at :63 (from: wave3 review; k6)
- **should** docs/briefs/m17/kit1/ke-report.md:1 the report has no review-rules part A self-check (grep finds none; ka, k3, k5, k6 and kr have one) → add the six one-line answers, each with its test (from: wave3 review; ke)
- **should** docs/driver-kit.md:62 "(plan1's verify counts of 3 and 30 differed because they counted differently)" is stated as fact, and ka-report.md Questions 4 says those numbers were not verified → remove the clause, or say what the 30 counts (the systestWidgets helper) (from: wave3 review; ka)
- **should** tools/brief-check-imports.sh:27-29 read_of's `(note)` and `:<from>-<to>` stripping has no test (no fixture's read: line carries either form) → add a fixture whose read: line has both and assert the import passes (from: wave1 review; k4)
- **should** tools/brief-check-imports.sh:47 `grep -qxF` matches read: by file only, while allow: accepts a folder, so `read: lib/` FAILs a test that imports `lib/a.dart` → accept a folder the way allow_covers does, or write "read: is file-only" in the header (from: wave1 review; k4)
- **should** tools/brief-check-workers.sh:6 the header line is 121+ columns (grep `^.{121,}$`), though k3-report.md:14 says it was re-wrapped under 120 → re-wrap the line (from: wave1 review; k3)
- **should** tools/brief-check.sh:13-30 the rule list in the header has no test-imports line, and the worker entry at :26-27 does not list dart run or dart format → add a test-imports line and add the dart commands to the worker entry (from: wave1 review; k3, k4)
- **should** tools/brief-check-workers.sh:9 the header says `FAIL worker <job>`, but a dart hit prints `FAIL worker-cmd <job>` (line 47) → name worker-cmd on that line (from: wave1 review; k3)
- **should** docs/briefs/m17/kit1/k4-report.md:30 says "four `HIT` lines" and then names three files (remoteshop1a/r1.md, cityS1/s1phone.md, hud4c/r.md) → state the real count, or list the fourth (from: wave1 review; k4)
- **should** tools/brief-check.sh:1-318 the file is 318 lines, over the ~300 target, and it grew over k4 (317) and k5 (318) → split the rule loop or the sourced rules into their own file in a later job (from: across jobs)
- **should** run.log:155-157 ka, k6 and ke were "applied by hand, not committed yet", then committed by the runner (run.log:163-165); the edits are not recorded, so the never-by-hand rule cannot be checked → record the hand edits in the three reports, or accept them as the owner's call (from: across jobs; run.log)
- **could** tools/check.sh:276 the summary prints the literal `packages/party_host/test/systest`, not the CHECK_SYSTEST_DIR path it counts (line 97); the "Logs: newest thumbparty-check-*" text is repeated at :121, :278 and :281 → take the path from one variable and keep the Logs text in one variable (from: wave3 review; ka)
- **could** tools/tests/sync-agents-test.sh:35-45 no case covers an absent skills source (brief item 4: "no error") or the default `--skills-dest` → add one case for each and a header line (from: wave3 review; k6)
- **could** tools/proc-mask.sh:8 the path rule `[/~]` does not match a backslash path (`\Users\[masked]`), so it passes unmasked, while the brief's test (b) forbids backslashes → add `\\` to the rule, with a case (from: wave3 review; ke)
- **could** tools/brief-check-imports.sh:38 the sed reads only single-quoted imports, so `import "../lib/a.dart";` is skipped silently → read double quotes too, or say in the header that only single quotes are checked (from: wave1 review; k4)
- **could** tools/brief-check-workers.sh:48 `${text:0:120}` is a bare 120 → a named constant with its reason (from: wave1 review; k3)
- **could** tools/brief-check-imports.sh:35 only entries ending `_test.dart` are picked, so an allow: folder holding test files (e.g. `test/`) is not checked → state it in the header, or check the folder's files (from: wave1 review; k4)
- **could** tools/tests/brief-check-workers-test.sh:5 the header says every hit is `FAIL worker <job>` and lists the banned words without dart run or dart format → update the header (from: wave1 review; k3)
- **could** tools/run-jobs.sh:285 the comment `# a row: \`no log\`` is stale since kr dropped that column (kr-report.md Questions 1; outside kr's allow:) → one-word edit in a later job (from: across jobs; kr)

## Open questions

1. Fixture test-imports-missing/test/a_test.dart (must #3): rename it, or exclude tools/tests/fixtures from mine.sh's test step? Suggested: exclude the fixtures folder, so the brief's file name stands.
2. The worker-cmd rule FAILs real briefs (k3-report.md:54-58 names remoteshop1a f1-f3 and r1; wave1 names board3m, map3, night2a too): reword those briefs, or keep the rule as written? Suggested: keep the rule and reword the briefs in their own jobs.
3. Does a `systestWidgets(` call count as a play test (systest_support.dart defines it)? Suggested: yes, so the count is 30.
4. ke case (b) exempts only the literal `flutter_tester/dart` (ke-report.md Questions 1). Suggested: accept.
5. `--skills-dest ""` falls back to the default (k6 Questions 1), while `--dest ""` exits 2. Suggested: exit 2, as --dest does.
6. Only top-level files of a skill folder are copied (k6 Questions 2). Suggested: keep it, and print a message for a skipped subfolder.
7. The default target `~/.claude/skills` (k6 Questions 3). Suggested: confirm it is intended.
8. dropped.txt lists k1 with no reason, and waves.txt still lists k1 in wave 1. Was the agent-text job dropped on purpose? Suggested: confirm, and record the reason in dropped.txt.
9. run.log:134-135 "checks failed twice" has no recorded cause, and the k4 fixture is the likely one (k4-report.md:31). Suggested: record the cause, from the check log if it exists.
10. The by-hand resumes of ka, k6 and ke (run.log:155-157). Suggested: accept, with the hand edits listed in each report; no re-run, since they are committed.
11. The worker-cmd label split (k3 Questions 2). Suggested: accept.
12. Folder allow vs file inside it across waves (k5 Questions 1). Suggested: accept the gap for kit1.
13. Is docs/briefs/m17/kit1/thumb-batch-draft.md in sync with .claude/agents/thumb-batch.md (k2 Questions 2)? Not read here. Suggested: diff them before the owner applies the draft.

## Numbers against targets

- tools/brief-check.sh: 318 lines, target about 300 (hard limit 400): over the target.
- tools/check.sh: 282 lines: under 300.
- tools/brief-check-imports.sh: 70 lines, under the 80 the k5 report set itself: met.
- tools/tests/brief-check-test.sh: 158 lines, under 500 (tests): met.
- tools/brief-check-workers.sh line 6: 121+ columns, target 120: missed.
- docs/briefs/m17/kit1/thumb-batch-draft.md: 52 lines; the k6 brief asks for a short pointer, and the body is still the whole protocol: missed.
- Play-test count printed 2 (check.sh:104); the folder has 30: missed.
- Test counts from the reports (not re-run): brief-check-test 14/14 (k5), run-refusals 31, verify-batch 38, run-wave-refusals 4, 3, 2, 4, check-summary 6/6, proc-mask 4/4, sync-agents 9 (k6), brief-check-test 12 (k4, before k5). No target is stated for these in the briefs read.

## Could not check

- Tests were not run (read-only job). Every pass count above is the worker's claim.
- docs/briefs/m17/kit1/STATUS.md does not exist, so no milestone targets were available.
- docs/coding-guidelines.md and docs/review-rules.md: the standing extract was used, not the full files.
- k3-report.md:54-58 brief line numbers (f1.md:4, f2.md:2, f3.md:3) were not re-counted against the briefs.
- ka-report.md:34 "driver-kit.md:68, not :67": not resolved; only driver-kit.md:61-62 was read.
- tools/brief-check-rules.sh and tools/brief-check-pins.sh (sourced by brief-check.sh) are not in the diff and were not read.
- .claude/agents/thumb-batch.md was not read (k2 Questions 2).
- tools/tests/check-failfast-test.sh and tools/tests/process3-fix1-test.sh were not opened.
- The whole diff was not read as one `git diff` output (it is about 1,840 added lines); the files named by the reports and findings were read.

## Commit message — a draft

Review of the kit1 run (k2-k6, ka, ke, kr): findings only

Read-only review of every job committed in kit1 against the coding
guidelines and review rules. Findings are in
docs/briefs/m17/kit1/REVIEW.md; no code, test or brief was changed.
Main points: the play-test count prints 2 where the folder holds 30,
the thumb-batch draft still holds the whole protocol, the k4 fixture
makes tools/mine.sh red, and the package: import branch of the
test-imports rule has no test.

## Status row

kit1 run review: done, 23 findings (4 must, 11 should, 8 could); open: play-test count 2 vs 30, thumb-batch draft not shrunk, mine.sh red on the k4 fixture, package: import untested, and owner calls on the fixture and the worker-cmd rule.

## Delete

- none
