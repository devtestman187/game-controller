# wave2-fx1 review report (fx1, k12, k13)

## Summary

- Verdict: small fixes. Counts: must 0, should 3, could 4.
- Diff read: f187b52c..d49cc198, 12 files (378 insertions, 17 deletions); the three job reports; run-findings.md (no entry about fx1, k12 or k13).
- Top three:
  1. tools/run-scope.sh:16 and :62 `export SELFTEST_ONLY` leaks into the runner's main shell, so a later `tools/check.sh` run there (tools/run-wave.sh:79) can run a narrowed selftest subset.
  2. tools/run-scope.sh:37 the narrowing also runs under `RUN_CHECK_FULL=1`, which the header (:9) says skips no suite.
  3. tools/run-wave.sh:195 k13 dropped the "by design" wording and the deletion note the brief asked for.
- fx1, k12 and k13 each match their brief's file list; no job changed a file outside its allow line.
- Checks: none run (read-only review). The red and green figures are the jobs' own, not re-run.

## Findings

- **should** tools/run-scope.sh:16 `export SELFTEST_ONLY` (and again at :62) puts the list into the runner's main shell: checks() runs there (tools/run-jobs.sh:339) and the over-cap verify runs `tools/check.sh $suites` there (tools/run-wave.sh:79), so a job whose `check:` line names `tools` runs only the narrowed scripts → set it as a plain shell variable and pass it on the check.sh line the way CHECK_SKIP is passed (tools/run-steps.sh:108).
- **should** tools/run-scope.sh:37 `scope_selftest` runs whenever the tools suite runs, including with `RUN_CHECK_FULL=1`, which the header (:9) says skips none of them; a full run now executes only the narrowed scripts → call scope_selftest only when `RUN_CHECK_FULL` is not 1, and add a case for it in tools/tests/check-scope-test.sh.
- **should** tools/run-wave.sh:195 the k13 brief required "by design" and the note that a wave review diff shows a deleting commit; the comment has neither → restore both on one more comment line (the brief allows 250 lines; the file is 249 and k13 Q2 wrongly calls 250 too many).
- **could** tools/run-wave.sh:102 the comment line is about 140 columns, over the 120-column rule → wrap it onto the next comment line.
- **could** tools/brief-check-rules.sh:25 the `fail` message is about 150 columns (:26 is about 150 too) → wrap each message across two lines.
- **could** tools/run-scope.sh:55 `git status --porcelain` then `sed 's/^...//'` gives `old -> new` for a rename and quoted paths for spaces; neither matches a case pattern, and a nested `tools/sub/x.sh` matches no `tools/*.sh` pattern, so a changed file is ignored → read the paths with `git status --porcelain -z`, or name the limit in the header.
- **could** tools/tests/run-pause-test.sh:31 case 4 covers only a missing report; the brief asked for "no report (or unreadable)" → add a case where the report path is a directory (sed fails) and expect rc 7.

## Decisions to confirm

- tools/run-scope.sh:59 "nothing matches" is read as "no test names any changed file" (k12 Q1): a wave touching one named and one unnamed tools file runs only the named test. The brief's wording allows the stricter reading (any unnamed changed file runs everything).
- tools/brief-check-rules.sh:24 `turns: 35 ` with a trailing space now FAILs because the field helper does not trim it (fx1 Q1). Stricter than before; the field helper was not read.
- tools/run-wave.sh:237 the Counts regex accepts both `must 0` and `0 must` (k13 Q1). Whether the review template writes either form was not read.
- tools/run-wave.sh:195 the wording dropped to fit the 250-line cap (k13 Q2); see the should above.

## Could not check

- not read in full: docs/coding-guidelines.md and docs/review-rules.md; the rules above were checked against the rule extract in the standing prompt.
- not read: docs/briefs/templates/job-review.md (the Counts format the wave review writes); tools/run-review.sh; tools/run-steps.sh and tools/run-jobs.sh (whole).
- the should on export (tools/run-scope.sh:16) assumes run-wave.sh runs in the runner's main shell: seen at tools/run-jobs.sh:339 and tools/run-wave.sh:79, not confirmed end to end.
- run-wave.sh at 249 lines was counted with Grep (`^` count), not wc.
- the `field` helper (trailing-space question) was not read.
- fx1 report says tools/mine.sh ran 0 files; k12 Q3 (the `clean` case passes before and after the change) is not explained and not checked.
- no tests were run; the review is read-only.

## Commit message — a draft

review: wave2-fx1 jobs (fx1, k12, k13): findings report

Read-only review of the three jobs against their briefs and the rules.
Findings: 0 must, 3 should, 4 could. Main ones: SELFTEST_ONLY is exported
into the runner's shell (run-scope.sh:16), it narrows the selftest run
under RUN_CHECK_FULL=1 (run-scope.sh:37), and run-wave.sh:195 lost the
wording the k13 brief asked for. No code changed; this report is the only file.

## Status row

wave2-fx1 review done: 0 must, 3 should, 4 could. Open: the SELFTEST_ONLY export and RUN_CHECK_FULL narrowing (tools/run-scope.sh), the run-wave.sh:195 wording, and the could items.

## Delete

- none
