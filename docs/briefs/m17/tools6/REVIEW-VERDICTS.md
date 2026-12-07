# tools6 verdicts on the stage A run review (REVIEW.md @7d4cca62), Dec 1 (main; Fable reviewed the plan)

Taken into stage B (the scoping folder/tools6-spec.md waves 4-6):
- must run-turn-cap-test.sh:55, :62 pass on the old code -> fx3 labels them regression guards.
- must refusals-test.sh:168-171 pass on the old checker -> k10a labels them regression guards.
- should brief-check-rules.sh:17 non-digit turns; brief-check-rules-test.sh:33 no-model turns 36; could :17 named 35 -> fx1.
- should driver-kit.md:37 Haiku sizes -> done by main (fe3fd63c).
- should run-wave.sh:194 deleted guard file; could :194 cwd repo; should :102 header -> k13 comments.
- should refusals.dart:283 `isGrep &&` untested -> k10a (`git log -O x` COUNTED).
- should verify-batch.sh:168 OK wording; open question 4 handcommit on MISSING; could verify-batch-test RESULT line -> fx2.
- should run-refusals.sh:2-7 header; could run-wave-refusals4-test.sh:57 name; open question 12 shared refusal-stops.txt -> k10b.
- should run-stop.sh:9-14 header; should run-stop-test.sh:240-248 cut case; could run-stop.sh offsets -> fx3.
- should run-turn-cap-test.sh:62 at-cap other rc -> fx3.
- should refusals-rules.md:20 git forms; open question 6 `--out`/`--ou` -> k10a.
- could dev-tools.md:464 -> k12.
- should G9 (open question 1): an existing test file is fine when the brief names it in allow: (COMMON.md, fe3fd63c).

Not taken (do not carry over):
- should fmt.sh:30, :32 symlink cases have no live test: no symlinks on this PC; noted for REPORT.md.
- should k9-report.md:9 figure; should f1-report.md and k1-report.md headings; should f1-report.md:22 and k5-report.md:30 tail-only green claims; could k3-report.md:39, k9-report.md:32, k4-report.md seconds, wave2-review-report.md:6 count, f1-report.md:8 line: committed reports are records and are not rewritten; the runner's checks are the evidence.
- could run-guard.sh:30/:44/:46 default; could check.sh:233 vs run-stop.sh:38 pattern; could run-refusals.sh:34/:66 header printf: next time those files are touched.
- open questions 2, 3, 7, 9: keep as built; 8: wording only; 10: answered (the wave 1 stops, k4 v1 and v2); 11: watch the first real killed row.

## Stage B wave 4 (k10a k10b k11), review wave1-k10a-review-report.md: must 0, should 11, could 3 (driver, Dec 1 22:5x)
- no must; no fix job. Review read its files (no refused call, 44 turns); "Could not check" lists tests it did not run (the runner's check ran them).
- should run-guard.sh:50 job_orphans has no test; run-wave.sh:174 job_orphans runs before refusals_park/apply_safe/turn_cap -> minor, code-health (the job's worker has finished; killing its orphan test processes early is harmless).
- should k10a-report.md:40 no RESULT line, refusals-test.sh:65 FormatException result unseen -> minor (the runner's check ran the file green).
- should refusals-test.sh:181-185, :179 and run-refusals-test.sh:215 pass on old code, unlabeled -> minor, code-health (label as regression guards).
- should 120-column overruns (refusals-test.sh:65,168; run-guard.sh:50; proc-sweep.sh:3; run-refusals.sh:98) -> minor, code-health.
- could proc-sweep-test.sh:53-57, run-guard.sh:35/:52 duplicate sed, run-refusals-test.sh:227 -> code-health.
- flagged `--ou` also catches `--ours` (refusals.dart:275): by design (spec: fail closed on any --ou word).

## Stage B wave 5 (k12 k13 fx1), review wave2-fx1-review-report.md: must 0, should 3, could 4 (driver 2, Dec 2 00:3x)
- no must; no fix job. Review: no refused call (0 stop 0 counted). k13 had 1 COUNTED refusal (`wc -l ...; grep -nE ... | tail`), no stop.
- should run-scope.sh:16/:62 `export SELFTEST_ONLY` stays in the runner shell -> minor (check_scope resets it before each combined check; only that check reads it), code-health.
- should run-scope.sh:37 narrowing under RUN_CHECK_FULL=1 contradicts header :9 -> minor, code-health (header or rule next touch).
- should run-wave.sh:195 "by design"/deletion-commit comment dropped (line limit) -> minor, code-health (comment only).
- could 120+ column lines (run-wave.sh:102, brief-check-rules.sh:25-26), run-scope.sh:55 porcelain renames/nested paths, run-pause-test.sh:31 no "unreadable" case -> code-health.
- k12 ladder 2, 37 turns over cap 35 (WARN, own checks passed, accepted); class of the earlier failure: brief.

## Stage B wave 6 (k14a fx2 fx3), review wave3-k14a-review-report.md: must 0, should 3, could 2 (driver 2, Dec 2 01:2x)
- no must; no fix job. 0 refusals in all four logs (0 stop 0 counted). Wave 6 first try failed the combined check (refusals-test fixture rows k2 k5 k6 syn-stop expected the old STOP counts; class brief: allow lacked the fixtures); one repair (k14a allow + repair note), then green (542 s).
- should refusals.dart:1 header still says COUNTED = inside the job's worktree -> minor, code-health (k14b rewrites the rule text; fix the header in the same touch).
- should verify-batch.sh:171 handcommit with MISSING and no hand commit prints OK; fx2's brief case (a hand commit outside done.txt) FAILs as asked -> invalid as a departure, minor.
- should k14a-report.md:25 refusals-test green not seen in full -> invalid (the runner's combined check ran it green after the fixture rows).
- could refusals-read-test.sh:37/:44 unlabeled regression guards; verify-batch.sh:171 line ~170 columns -> code-health.
- fx3-report.md: worker stopped at a TIMEOUT of run-stops-test.sh (a test that fx3 did not need; the runner's combined check ran the tools suite green) -> note only.

## Stage B wave 7 (k14b), review wave4-review-report.md: must 0, should 3, could 1 (driver 3, Dec 2)
- no must; no fix job. k14b committed 517f09c2 on its third run (try 3 after main's whole-file brief fix; green).
- should refusals-rules.md:22 stale "below 0 is STOP" sentence -> minor, code-health (also run-review finding).
- should refusals_files.dart:40 no-tree branch untested -> minor, code-health (add a case without --tree).
- should refusals-test.sh:110 no outside-path + sed -i case -> minor, code-health.
- could refusals-read-test.sh:50 loop case already pinned at refusals-test.sh:122 -> minor, code-health.
- Run review (REVIEW.md): must 0, should 14, could 16; left for main's wrap-up (open questions 1-8 there are design calls for main).
