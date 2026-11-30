# symbols1 windows: report

## Summary

Read windows.md, COMMON.md, SPEC.md and ci-windows.patch. No code or CI file changed; this report is the only output.

Patch summary (ci-windows.patch, one file: .github/workflows/release.yml, hunk @@ -194,10 +194,19 @@):

1. "Install sentry-cli" step: curls sentry-cli-Windows-x86_64.exe from github.com/getsentry/sentry-cli releases at `${SENTRY_CLI_VERSION}` (env, pinned 2.46.0 at release.yml line 41) into `$RUNNER_TEMP/sentry-bin`, adds that folder to GITHUB_PATH via cygpath, runs `--version`.
2. Windows build: adds `--split-debug-info=build/symbols/windows` to the existing `flutter build windows --release`. Other flags and dart-defines unchanged.
3. "Upload the TV debug symbols" step (working-directory tv_test_app): runs `bash ../tools/sentry-upload.sh thumbparty-tv build/symbols/windows build/windows/x64/runner/Release`.
4. Secrets/vars read: secrets.SENTRY_AUTH_TOKEN (upload step env only). Vars: none new; SENTRY_DSN_TV is already used by the build step. SENTRY_ORG is not passed, so the script default `thumbparty` applies.
5. No `if:` guard on the upload step, so it also runs on workflow_dispatch (test run). Spec only guards the Play uploads; confirm that is intended.
6. Checks for the run: "Install sentry-cli" prints a 2.46.0 version line; the upload log shows `upload ok thumbparty-tv <N> files` with N > 0; the Sentry thumbparty-tv project lists Windows debug files; the build step still succeeds with the extra flag.

Tests: none run. The brief is tests-first exempt (CI configuration). `tools/tests/symbols-guard-test.sh` does not exist in the repo yet (see Questions).

## Hand-over

- Patch not applied; the runner applies ci-windows.patch.
- Nothing staged or committed by me.

## Questions

1. The guard test `tools/tests/symbols-guard-test.sh` named in windows.md and SPEC.md does not exist; is it still to be written in another job?
2. The sentry-cli download has no checksum check (SPEC.md lists this as an open item). Is that accepted for the Windows step too?
3. The Windows upload runs on manual dispatch as well as tag releases; SPEC.md guards only the Play uploads. Keep it that way?
4. The Windows asset name `sentry-cli-Windows-x86_64.exe` is not verified here (no network check); the one manual run must prove it.
5. On the Windows runner the script runs under Git Bash and calls `find`; confirm the run picks Git's find, not Windows find.exe.

## Commit message — a draft

Document Windows TV symbol upload plan (CI patch summary)

Summarise ci-windows.patch for the symbols1 job: sentry-cli install,
--split-debug-info=build/symbols/windows, and the thumbparty-tv upload.
No CI file is changed here; the runner applies the patch. The one
manual run must prove the sentry-cli asset name and the upload count.

## Status row

symbols1 windows: patch summarised (report only); CI patch not applied, guard test file missing, Windows run not yet proven.

## Delete

- none
