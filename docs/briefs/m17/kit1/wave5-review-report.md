# Wave 5 review: kit1 f4 (mine.sh skips tools/tests/fixtures)

Read-only review. Diff read: `git diff --stat` and `git diff 7fff4c22..cd4b8929` on `tools/mine.sh` and `tools/tests/mine-test.sh` (f4-report.md is the third changed file, read whole). Brief f4.md, f4-report.md, review-rules.md, run-findings.md read.

## Summary

Verdict: small fixes
Counts: must 0 · should 3 · could 1
1. mine.sh:206-207 — a fixture `.dart` path still adds package `""` to `packages`, so `dart analyze` runs on the root (not run; see Could not check).
2. f4-report.md:1 — no part A self-check lines and no Summary block (run-findings.md:2 logs this).
3. f4-report.md:17 and :41 — the brief's `tools/mine.sh` check showed 0 files and 0 packages, yet the Status row says done.

## Findings

- **should** tools/mine.sh:206-207 (and :198) fixture `.dart` paths are not skipped in `collect`, so `packages` gets `""` and `analyze_packages` runs `dart analyze --fatal-infos .` on the root when only the fixture changed; its `package:app/screen.dart` import does not resolve, so the analyze step can go red the same way the test step did → skip `tools/tests/fixtures/*` in `collect` as well, and add a case that the analyze stub log has no line for the root package.
- **should** docs/briefs/m17/kit1/f4-report.md:1 the report has no answers to part A (A1 to A6, one line each) and no Summary block, both required by review-rules.md A and the run log → add the six one-line answers and a Summary block (A1 "not affected": the change is in a dev script).
- **should** docs/briefs/m17/kit1/f4-report.md:17 and :41 the only real-repo check printed `0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`, so the real-repo behaviour is unproven, but the Status row reads "done" → write "done in the self-test; real-repo run open" in the Status row, or re-run the check in a worktree where mine.sh sees the edits.
- **could** tools/mine.sh:235 and :241 the literal `tools/tests/fixtures/*` appears twice → name it once near the top of the script so one edit changes both loops.

## Decisions to confirm

- The owner decided "skip tools/tests/fixtures" (f4.md:6). The worker's fix covers `fill_tests` only, so the owner may want the analyze path covered too (first finding).
- The root package printing `NO TESTS .` for root-only changes is inferred, not run (f4-report.md:18, question 2). Owner to decide whether that is acceptable.

## Could not check

- The red run: the `FAIL` line quoted in f4-report.md:13 was not reproduced (`tools/tests/mine-test.sh` not run; this job is read-only).
- The analyze finding: `dart analyze .` on a root with no pubspec was not run; the finding rests on the code path at mine.sh:198 and :206-207.
- The real-repo run: why `tools/mine.sh` reported 0 files in this worktree (f4-report.md question 1) was not investigated.
- Part A host-setup claims: no code outside the two shell files changed, so the TV, phone and version rows are not affected; not verified beyond that.

## Commit message — a draft

review: kit1 wave 5 review of f4 (fixture skip in mine.sh)

Read-only review of the f4 change. Findings: 0 must, 3 should, 2 could.
The fixture skip covers the test step only; the analyze path
(tools/mine.sh:206-207) still sees fixture .dart files. f4-report.md
lacks the part A self-check and the Summary block. The real-repo
mine.sh run showed 0 files, so it is not yet proven.

## Status row

kit1 wave 5 review of f4: 0 must, 3 should, 1 could. Open: the analyze path for fixtures (mine.sh:206-207) and the f4 report's missing part A block and Summary.

## Delete

- none
