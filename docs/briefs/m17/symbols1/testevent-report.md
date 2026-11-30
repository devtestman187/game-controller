# symbols1 testevent: report

## Summary

Read-only job: this report is the only file changed. No CI file, script, or app code was touched.

Patch summary (`docs/briefs/m17/symbols1/ci-testevent.patch`, one hunk in `.github/workflows/release.yml` at line 137, after the Android Sentry upload and before "Name the bundles"):

1. Adds one step, "Send a test event to each Sentry project (manual run only)".
2. Guard: `if: github.event_name == 'workflow_dispatch'`, so it runs only on a manual run.
3. Reads two repository vars, not secrets: `SENTRY_DSN_PHONE` and `SENTRY_DSN_TV`, passed as `DSN_PHONE` and `DSN_TV`.
4. Sets `TEST_NAME=symbols-test-<run id>` from `github.run_id`; this is used as both release and dist.
5. Loops over `phone` and `tv`, choosing the matching DSN for each.
6. Fails with `test event FAILED thumbparty-<app>: no DSN` and exit 1 if a DSN is empty.
7. Masks the DSN with `::add-mask::` before it is used, so it is not printed in the log.
8. Runs `SENTRY_DSN=<dsn> sentry-cli send-event -m "symbols1 test event run <id>" -r <TEST_NAME> --dist <TEST_NAME>`, with stdout sent to /dev/null.
9. On success prints `test event sent thumbparty-<app>`.
10. The step does not read `SENTRY_AUTH_TOKEN` and does not upload anything; it only sends one event per project.
11. What to check in the one owner-approved manual run: two log lines `test event sent thumbparty-phone` and `test event sent thumbparty-tv`; in each Sentry project an event whose release and dist are `symbols-test-<run id>`; no DSN value anywhere in the log.
12. The step fails the job if sentry-cli is missing or the send fails, since `set -euo pipefail` is on and there is no `continue-on-error`.

Checks: `tools/mine.sh` is run after this report is written (see Hand-over).

Self-check (review-rules part A):
1. Host setups: not applicable; CI-only change, no app host code.
2. Kept state: none; the step keeps no state.
3. Combinations: not applicable to app UI.
4. Only the report file is changed, inside `allow:`.
5. Nothing overstepped; no file needed that is outside `allow:`.
6. Looks: not applicable; no UI.

Decisions:
- Summary kept to 12 numbered points, as the brief asks.
- Did not open `release.yml` itself: the brief names only the patch.

## Hand-over

- Files changed: `docs/briefs/m17/symbols1/testevent-report.md` (new; this report).
- The job's tests-first exemption stands: the guard test `tools/tests/symbols-guard-test.sh` and one owner-approved manual run prove the patch.
- Not run: `tools/check.sh` (per the brief, the script runs its format check after this job).

## Questions

1. Does `sentry-cli send-event` accept `--dist` in the pinned version 2.46.0? The patch relies on it; the brief does not say. Worth checking before the manual run.
2. Which job does the new step sit in? The hunk is after the Android upload, so it runs only if that job runs; a Windows-only dispatch would not send the TV test event. Confirm with the owner.
3. The DSNs are read from `vars`, not `secrets`. The SPEC says masked, which the patch does. Owner to confirm the DSN is acceptable as a repo variable.
4. The step assumes `sentry-cli` is already on PATH from an earlier step; the pinned install lives elsewhere in `release.yml`, which was not read here.

## Commit message — a draft

Add a manual-run test event to each Sentry project

Send one `sentry-cli send-event` per project (phone, tv) on workflow_dispatch only,
tagged with release and dist `symbols-test-<run id>`, so the owner can check that
the Sentry projects accept events before relying on symbol uploads. DSNs come from
repo vars and are masked. Logs `test event sent thumbparty-<app>` per project.
Not run in CI yet; proven by the guard test and one owner-approved manual run.

## Status row

symbols1 testevent: patch summarised and report written (done); the manual run that proves the test events and the sentry-cli --dist flag are open, owner to approve.

## Delete

- none
