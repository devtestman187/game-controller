# symbols1 wave 1 review: guard job

## Summary

Verdict: small fixes
Counts: must 0 · should 2 · could 3
1. guard-report.md:35 the commit draft says the change is covered by the owner's manual run; that run has not happened (run.log has no such entry).
2. guard-report.md:32-33 the commit draft says a manual run "builds and archives symbols"; this change adds no symbols build (that is ci-android.patch).
3. The change itself is correct: both Play `if:` gain `github.event_name != 'workflow_dispatch'` (release.yml:131, :141), the GitHub Release step stays tag-only (release.yml:197), and the existing conditions and secrets are unchanged.

## Findings

- **should** docs/briefs/m17/symbols1/guard-report.md:35-36 The commit draft says the change is "Covered by the owner-approved manual run", but no such run has happened (run.log has none) → write "Not yet proven: the owner's manual run is pending" in its place.
- **should** docs/briefs/m17/symbols1/guard-report.md:32-33 The draft says a manual run "builds and archives symbols", which this one-line `if:` change does not do (the symbols build is in ci-android.patch, not yet applied) → say the manual run "builds and archives the bundles but does not publish to Play".
- **could** docs/briefs/m17/symbols1/guard-report.md:25 The hand-over says "Patch not applied", which is stale: run.log:18 records ci-guard.patch applied and committed as 44662693 → add "applied by the runner in 44662693" so Claude does not re-apply it.
- **could** .github/workflows/release.yml:1-2 The header says "Store builds for every tag" and does not say that a manual run now skips both Play uploads → add one comment line under the header saying so, with the reason.
- **could** docs/briefs/m17/symbols1/guard-report.md:20 Question 1 asks who creates tools/tests/symbols-guard-test.sh; it is not missing from this job's scope: test.md (job "symbols1 test") creates it, so the answer is "the test job" → answer it in the report and close it.

## Decisions to confirm

- The runner, not the worker, applied ci-guard.patch to .github/workflows/release.yml (run.log:18, commit 44662693 by the runner's account). The brief says the runner applies patches, so this is in process, but Claude should confirm it was the intended path.
- The worker summarised the patch as adding no steps and did not force the brief's "what each added step does" wording. This is correct for this patch, and the report says so (guard-report.md:16).
- The guard has no in-repo test in this job by design (tests-first exempt). It is pinned only once test.md's job writes tools/tests/symbols-guard-test.sh; until then a bad edit to the guard `if:` would pass CI unnoticed.

## Could not check

- The owner's manual `workflow_dispatch` run: not performed, so "both Play steps skipped" is unverified.
- docs/briefs/m17/symbols1/run-findings.md: does not exist, so there are no "passes on the old code" entries to check.
- tools/tests/symbols-guard-test.sh: absent (expected, created by the test job), so no test result exists for these guards.
- YAML validity and the `if:` expression: not run (no actionlint here; I read the lines only).
- docs/briefs/m17/symbols1/STOP.md (untracked in git status): not read, not in this job's read list.

## Commit message — a draft

Review wave 1 guard job: report only, no code change

Records the review of the Play upload guard (44662693) against its
brief. No code or document changed except this report. Findings: two
claims in guard-report.md's commit draft (owner run, symbols build) are
not yet true; the hand-over is stale. Fixes are for the guard job's
author or Claude to apply.

## Status row

symbols1 wave 1 review (guard): done, verdict small fixes (0 must, 2 should, 3 could); open: the two commit-draft claims in guard-report.md, the stale hand-over, the header comment in release.yml, and the owner's manual run.

## Delete

- none
