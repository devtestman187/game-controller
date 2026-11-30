# Review: wave1-script (tools/sentry-upload.sh and its test)

## Summary

- Verdict: **small fixes**
- Counts: must 0 · should 4 · could 2
- Top findings:
  1. `tools/sentry-upload.sh:34`: a failing `find` inside `$(( ))` does not stop the script, so the count can drop silently. This contradicts the "fails loudly" claim.
  2. `tools/sentry-upload.sh:2-3`: the header says the release workflow calls the script; no file in `.github/` does (the wiring is open).
  3. `tools/tests/sentry-upload-test.sh:119-125`: case (f) passes on a missing script, so it proves nothing by itself.
- Re-run by me: `bash tools/tests/sentry-upload-test.sh` gives 22 of 22 PASS, matching the report.
- The report's counts (22 cases; 5 of 22 on the missing script) check out against the test file.

## Findings

- **should** tools/sentry-upload.sh:34 `files=$((files + $(find "$path" -type f | wc -l)))` swallows a failing `find` (for example an unreadable subdirectory): the arithmetic expansion's status is what the assignment returns, so `set -o pipefail` never stops the script and the upload goes on with a short count → take the count in its own statement, `n="$(find … | wc -l)"`, and on failure print `upload FAILED <project>` and exit 1 (the report's Question 2 says it "still fails loudly", which is not so).
- **should** tools/sentry-upload.sh:2-3 the header says "the release workflow calls it with no continue-on-error", but nothing in `.github/` calls it (grep count 0) and the report's status row lists the wiring as open → say it is meant to be called by the release workflow, or leave the workflow claim out until it is wired.
- **should** tools/tests/sentry-upload-test.sh:119-125 case (f) checks only that the token is absent from the output and the log, and on the missing script both are empty, so it passes (the report's "by accident") → assert first that `$seen` holds the `upload ok` line (a positive control), then check the token.
- **should** tools/tests/sentry-upload-test.sh:42 no case sets `SENTRY_ORG`; the override on tools/sentry-upload.sh:27 (`org="${SENTRY_ORG:-thumbparty}"`) is untested, so a script that ignores it would pass → add a case with `SENTRY_ORG=other-org` expecting `--org other-org` in the fake's log.
- **could** tools/sentry-upload.sh:14 the usage branch with only a project (`$# -lt 2`) is not covered: case (g) runs with no arguments only → add `run thumbparty-phone` expecting exit 1 and 0 calls.
- **could** tools/tests/sentry-upload-test.sh:127-130 case (g) would still pass if the usage check were removed, since with no project the script would fail on the token or the count anyway; the check is only as strong as its exit-status line → assert the usage text on stderr as well as exit 1.

## Decisions to confirm

- The usage check also rejects a project with no paths (script.md step 2 names only the missing project; SPEC says "Missing project argument: exit 1"). Why: keeps the usage message clearer than the zero-files failure; the report lists it.
- sentry-cli's own output is not suppressed, so the CI log shows its lines before `upload ok …`; SPEC says "print exactly `upload ok …`". Why: keeps debug output; owner to choose.
- Failure lines go to stdout and the usage line to stderr. Why: mixed streams; no SPEC rule covers it.
- The token check runs before the path check, so an unset token with no files reports "no token". Why: not in SPEC; harmless.

## Could not check

- The bash behaviour in finding 1 (a failing command substitution inside `$(( ))` not stopping under `set -e`/`pipefail`) is from reading bash semantics: I tried a one-line probe and it was refused, so it is not run.
- `tools/mine.sh` RESULT ok (report line 8) was not re-run.
- The brief asked for the style of `tools/tests/affected-test.sh:1-30`; I did not open it, so style was not compared.
- The real sentry-cli behaviour (`--wait`, org and project names, token scope) cannot be checked here: no network, no real CLI.
- `check format` was not run; shell files have no formatter in the repo's checks.

## Commit message

Review of wave1-script: sentry-upload findings

Review only; no code changed. Findings: the count step can
fail silently (pipefail does not stop it inside $(( ))), the
header claims a workflow call that is not wired yet, case (f)
passes on a missing script, and SENTRY_ORG and the project-only
usage are untested. Fixes are for the next brief.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

symbols1 wave1-script review: done = read-only review of tools/sentry-upload.sh and its test (22/22 re-run PASS); open = fix the count step, the header claim, the vacuous token case, and add the SENTRY_ORG and usage tests.

## Delete

- none
