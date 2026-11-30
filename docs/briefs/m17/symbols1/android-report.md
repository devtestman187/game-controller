# symbols1 android: report

## Summary

Read-only job: the brief asks for a summary of `ci-android.patch`. No other file changed; no tests run beyond `tools/mine.sh`.

Patch summary (`.github/workflows/release.yml`, from `ci-android.patch`):

1. `env` adds `SENTRY_CLI_VERSION: '2.46.0'`, pinned, used by the install step.
2. "Install sentry-cli" (android job, after `Get packages`): creates `$RUNNER_TEMP/sentry-bin`, downloads `sentry-cli-Linux-x86_64` from the official getsentry/sentry-cli release for that version with `curl -fsSL`, no checksum, `chmod +x`, adds the dir to `GITHUB_PATH`, runs `--version`. Reads no secrets.
3. Phone appbundle build adds `--split-debug-info=build/symbols/android` (no `--obfuscate`). Reads `vars.SENTRY_DSN_PHONE` as a dart-define, as before.
4. "Upload the phone debug symbols to Sentry" (in `controller_app`, after the phone build): runs `bash ../tools/sentry-upload.sh thumbparty-phone build/symbols/android build/app/intermediates/merged_native_libs/release`. Reads `secrets.SENTRY_AUTH_TOKEN` into env `SENTRY_AUTH_TOKEN`. Uploads before the Play upload.
5. TV appbundle build (`tv_test_app`) adds the same `--split-debug-info=build/symbols/android`. Reads `vars.SENTRY_DSN_TV`, as before.
6. "Upload the TV debug symbols to Sentry" (in `tv_test_app`, after the TV build): same script call with `thumbparty-tv`, same paths, same secret.
7. No `continue-on-error` on either upload, matching SPEC.md.

What to check in the run:

- The `sentry-cli --version` line prints 2.46.0 in the install step.
- Each upload log ends with `upload ok thumbparty-phone <N> files` / `upload ok thumbparty-tv <N> files` with N > 0. `FAILED ... no token` means the secret is missing in the environment; `0 files` means the split-debug-info path is wrong.
- The merged native libs path is optional; the script drops it when absent, so its absence is not a failure.
- Paths are relative to each step's `working-directory`; `../tools/sentry-upload.sh` must exist at the repo root in the checkout.
- The upload runs for `workflow_dispatch` as well as tag runs (see Questions).

## Self-check (review-rules part A)

1. Host setups: not applicable; CI configuration only, no app code.
2. Kept state: not applicable.
3. Combination with other states: not applicable.
4. Stayed in the allowed file: yes; only this report was written.
5. Stops: none needed; nothing in the patch conflicts with SPEC.md, except the open items below.
6. Looks: not applicable; no UI changed.

Tests-first: exempt CI configuration (brief header). The guard test `tools/tests/symbols-guard-test.sh` is not run by this job.

## Decisions

- Summarised the patch as written and did not compare it line by line against the live `release.yml`, because the brief says to change no other file and to read only the named inputs.

## Hand-over

- Read: COMMON.md, SPEC.md, ci-android.patch, and the brief.
- Check: `tools/mine.sh` (run after writing, see result below).

## Questions

1. SPEC.md says both Play upload `if:` lines get `github.event_name != 'workflow_dispatch'`. This patch does not touch them. Is that in another patch (ci-play or similar), or still missing?
2. The symbol uploads are not guarded against `workflow_dispatch`, so a manual test run also uploads symbols. Is that intended? SPEC.md only guards the Play uploads.
3. The sentry-cli download has no checksum (SPEC.md lists this as an open item). Should the owner accept that before the first real run?
4. The install step uses `Linux-x86_64`. Confirm the android job `runs-on` is Linux x86_64 (not in this patch).

## Suggestions

- After the first real run, check the Sentry project shows the Dart and native symbols as "found" before relying on the uploads.
- Consider `sha256sum -c` against a checksum pinned in the repo once the owner decides how to source it.

## Commit message

Summarise the Android Sentry symbol upload patch (draft, not committed)

## Status row

symbols1 android: patch summarised in android-report.md; open: Play `if:` guards (Q1), dispatch uploads (Q2), no sentry-cli checksum (Q3), runner OS (Q4); the run is not yet proven.

## Delete

- none
