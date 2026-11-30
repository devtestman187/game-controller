# symbols1 script: report

## Summary

- Tests first: `tools/tests/sentry-upload-test.sh` written before the script, run against the missing script: 5 of 22 passed (only the "never called" and token cases passed, by accident).
- `tools/sentry-upload.sh` written per SPEC "Upload script": `bash tools/sentry-upload.sh <project> <path>...`, `set -euo pipefail`, `SENTRY_CLI` (default `sentry-cli`), `SENTRY_ORG` (default `thumbparty`), no `set -x`, token never printed.
- Ran `bash tools/tests/sentry-upload-test.sh`: 22 of 22 PASS. The fake sentry-cli is a script in a temp dir; no network, no real sentry-cli.
- Ran `tools/mine.sh`: `RESULT: ok` (0 files formatted, 0 packages analyzed or tested; it covers Dart only, so the shell test above is the real check).
- Did not run `tools/check.sh`; the script runs `check format` after this job.
- No other files changed. No debug code left (no `set -x`, no prints in the test beyond PASS/FAIL).

## Test values

Each file the test creates is one byte: `symbols/a.sym` and `symbols/b.sym` (2 regular files). `empty/` has 0 files. `missing/` does not exist.

| Case | Input | Expected | Observed |
|---|---|---|---|
| a | `thumbparty-phone symbols` | exit 0, `upload ok thumbparty-phone 2 files`, 1 call: `debug-files upload --wait --org thumbparty --project thumbparty-phone <dir>` | all PASS |
| b | `missing symbols` | exit 0, `2 files`, call with only `<dir>` | all PASS |
| c | `missing empty` | exit 1, prefix `upload FAILED thumbparty-phone`, 0 calls | all PASS |
| d | `FAKE_RC=1 symbols` | exit 1, prefix `upload FAILED thumbparty-phone`, 1 call | all PASS |
| e | token unset, then empty | exit 1, prefix `upload FAILED`, 0 calls, both | all PASS |
| f | token `tok-SECRET-123` | not in the captured output or the fake's log (all cases) | PASS |
| g | no arguments | exit 1, 0 calls | PASS |

Missing-only and empty-only paths give `N = 0`, which fails before sentry-cli runs. Positive counts only come from `find <path> -type f`.

## Self-check (review-rules part A)

1. Host setups: not applicable; this is a CI upload tool, not a host. Checked by reading the script only.
2. Kept state: none. The script keeps only the in-process list of existing paths and the count; nothing survives the run. The test's temp dir is removed by its EXIT trap.
3. Combination with pause menu, host away, player away, "Get ready", dropped link, results, leaving: not applicable.
4. Stayed in the job's folder and inside `allow:`: yes (two tools files plus this report).
5. Stopped rather than overstepped: nothing needed a stop. Open questions are listed below.
6. Looks: not applicable (no UI).

## Decisions

- The no-project check also requires at least one path (`$# -lt 2`). A project with no paths would fail at the zero-files check anyway, so the usage message is the clearer exit.
- Failure lines go to stdout, as SPEC's `print` wording suggests. The test captures both streams, so it does not matter for the test.
- Missing project prints a one-line usage to stderr with exit 1; the brief does not name its text.
- `files` is counted with `find -type f | wc -l` in a command substitution, and the sum is done with `$(( ))`. Whitespace from `wc` is tolerated by arithmetic.

## Questions

1. sentry-cli's own output is not suppressed, so a real run prints its lines before `upload ok ...`. SPEC says "print exactly `upload ok <project> <N> files`". Should the script hide sentry-cli's output (for example `>/dev/null`), or keep it in the CI log for debugging? I kept it; the fake prints nothing, so the test cannot show the difference.
2. `set -o pipefail` with `find` on an unreadable path exits non-zero with no `upload FAILED` line. It still fails loudly, but without the usual message. Should the count step be wrapped in a message?
3. `1 files` (plural) follows SPEC exactly. Keep it, or print `1 file`? SPEC says `<N> files`, so I kept it.

## Suggestions

- `tools/selftest.sh` should list `tools/tests/sentry-upload-test.sh` so the self-test runs it; I did not touch that file (not in `allow:`).
- Real-upload behaviour (the `--wait` flag, the org/project names, the token scope) is unproven here: no network and no sentry-cli. Needs one real run from CI.

## Hand-over

- Changed: `tools/sentry-upload.sh` (new), `tools/tests/sentry-upload-test.sh` (new), this report (new).
- Checks: `bash tools/tests/sentry-upload-test.sh` 22 of 22 PASS; `tools/mine.sh` RESULT ok (covers Dart only).
- Not done: `check format` (the script runs it), CI wiring (other briefs).

## Commit message

Add tools/sentry-upload.sh: fail-loud debug file upload

Adds the one place that uploads debug files to Sentry. It takes a project and
paths, skips paths that do not exist, counts the regular files, and fails when
there is no token, no files, or sentry-cli fails. The token is never printed.
tools/tests/sentry-upload-test.sh runs 22 cases against a fake sentry-cli (no
network): arguments, counts, skipped paths, failure exits and token leaks.
Wiring into the release workflow is a separate job.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

symbols1 script: done = tools/sentry-upload.sh and its 22-case fake-cli test (22/22 PASS); open = wire it into the release workflow, the real upload not yet tried (no network here), and add the test to tools/selftest.sh.

## Delete

- none
