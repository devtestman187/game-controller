# symbols1 wave 3 (windows) review

## Summary

Verdict: **needs Claude**.
Counts: must 1, should 1, could 1.
1. must: commit e8ad919b changes `.github/workflows/release.yml` (+15 lines, the whole ci-windows.patch hunk), while its commit message and windows-report.md say no CI file changed and the brief forbids hand edits to `.github/`.
2. should: windows-report.md has no review-rules part A self-check (A1 to A6), which guidelines §11 requires.
3. could: release.yml:41 cites a "Debug symbols" section in docs/release.md that does not exist.
The patch hunk matches ci-windows.patch line for line, and the sentry-upload.sh arguments, the 2.46.0 pin and the no-guard upload match the report.

## Findings

- **must** .github/workflows/release.yml:197 e8ad919b adds the Windows hunk (lines 197 to 222) to a commit whose message and windows-report.md:5 say no CI file changed; the brief (windows.md:2) forbids hand edits to `.github/` → Claude to say whether the runner applied the patch; then either correct the commit message and report to say so, or drop the hunk from the job's commit.
- **should** docs/briefs/m17/symbols1/windows-report.md:3 the report has no part A self-check (host setups, kept state, state combinations, folder, stop, look), which guidelines §11 asks for, even if each line is "not affected" → add one line per A1 to A6, with the test or the reason it does not apply.
- **could** .github/workflows/release.yml:41 the comment cites docs/release.md "Debug symbols", but docs/release.md has no such heading (its Sentry section is "### 8. Sentry crash reports" at line 79) → point the comment at that heading or add the section in the docs job. This line is from the base commit, not from this job's diff.

## Decisions to confirm

- The Windows upload (release.yml:222) runs on workflow_dispatch too; the Android uploads (release.yml:122 and 139) do the same, and SPEC.md:15 guards only the Play uploads. Why: a manual test run then sends debug files to the production `thumbparty-tv` project.
- The sentry-cli download (release.yml:202) has no checksum; the Linux step (release.yml:102) is the same, and SPEC.md:19 lists it as open. Why: a tampered binary would run with the upload token.
- Who committed the release.yml hunk (finding 1): the git log shows only e8ad919b in the range; the file does not say whether the runner or the worker did it.

## Could not check

- docs/briefs/m17/symbols1/run-findings.md does not exist, so no run-finding applies to this job.
- The sentry-cli asset name and the 2.46.0 release exist only on GitHub; no network check here.
- Whether `find` in tools/sentry-upload.sh:34 resolves to Git's find on windows-latest (the worker's question 5); not verifiable from the repo.
- tools/tests/symbols-guard-test.sh is absent; test.md (job "symbols1 test") creates it, so no guard test covers this hunk yet.
- The workflow was not linted (actionlint not run; installing it is out of scope) and the Windows build with `--split-debug-info` was not run.

## Commit message — a draft

Review wave3 Windows symbols job (findings only)

Read-only review of e8ad919b against windows.md, the review rules and the
coding guidelines. Changes no code. Findings: release.yml hunk committed
against the brief's rule, self-check missing from windows-report.md, and
a dead docs anchor in release.yml:41 (base commit).

## Status row

symbols1 wave3 (windows) review: done; open: release.yml hunk in e8ad919b vs its message (must), part A self-check missing (should), docs anchor (could).

## Delete

- none
