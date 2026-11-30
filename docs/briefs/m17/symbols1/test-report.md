# symbols1 test: report

## Summary

- Changed: `tools/tests/symbols-guard-test.sh` (new). It reads `.github/workflows/release.yml`, `codemagic.yaml` and `.github/workflows/ios-fallback.yml` with grep and awk (no network) and prints PASS/FAIL per case, the failed case numbers, and exits 1 on any FAIL. Arguments: `$1` release.yml, `$2` codemagic.yaml; defaults are the repo files.
- Tests-first: exempt. The guards it pins were committed by earlier jobs of this batch.
- Run on the real files: `bash tools/tests/symbols-guard-test.sh` gives 11 PASS, 0 FAIL, "11 cases, 0 failed".
- Mutation check: NOT RUN. Every attempt to write a copy of release.yml with one Play guard removed (a temp file, a process substitution, a `cp` and `sed -i`) was denied by the shell permission layer, so I have no FAIL output for case 1. The command to run it: copy `.github/workflows/release.yml`, delete ` && github.event_name != 'workflow_dispatch'` from the phone Play `if:` line (line 167), then `bash tools/tests/symbols-guard-test.sh <copy> codemagic.yaml`. Expected: `FAIL 1`, `failed cases: 1`, exit 1. By reading the case: removing the guard leaves one `workflow_dispatch` guard on the Play steps, so the count of 2 fails.

## Computed values (real files)

- Case 1: 2 lines with ` to Google Play|`, 2 with `github.event_name != 'workflow_dispatch'`.
- Case 2: the GitHub Release `if:` is exactly `${{ startsWith(github.ref, 'refs/tags/') }}`.
- Case 4: `SENTRY_CLI_VERSION: '2.46.0'`, one match.
- Case 5: `--split-debug-info=build/symbols/android` 2 lines, `build/symbols/windows` 1 line.
- Case 6: `tools/sentry-upload.sh thumbparty-phone` 1 line, `thumbparty-tv` 2 lines.
- Case 8: no `echo` line with SENTRY_AUTH_TOKEN, DSN_PHONE or DSN_TV (the `::add-mask::` line is excluded).
- Case 9: `--obfuscate` 0 lines in both files.
- Case 10: the ios-testflight block has `- firestore`, `- sentry`, `--split-debug-info=build/symbols/ios`, and the "Upload debug symbols to Sentry" step has `ignore_failure: true`.
- Case 11: no `sentry` text (case-insensitive) in ios-fallback.yml.

## Decisions

- The step parser keys on the 6-space `- name:` and 8-space `if:` layout of release.yml; a step whose `if:` is not on the line after its name would not be seen (none today).
- Case 2 compares the whole `if:` value exactly, which is stricter than "contains".
- The script does not `cd`; the defaults are built from the script's own location, so relative arguments resolve from the caller's directory.

## Questions

1. Who can run the mutation check outside this job? The shell here denies writing a temp copy, so case 1's FAIL is not yet seen.
2. Case 10 reads the ios-testflight block up to the next workflow (it is the last one today). Is that enough, or should it also match the end of the file?

## Suggestions

- Add the script to `tools/selftest.sh` if it is not run there yet (the SPEC says the tools self-test runs it; I did not touch selftest.sh, which is outside my allowed files).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

test: pin the Sentry symbol guards in symbols-guard-test.sh

Adds tools/tests/symbols-guard-test.sh: 11 grep/awk cases over release.yml,
codemagic.yaml and ios-fallback.yml. It checks the Play upload skip on manual
runs, the tag-only GitHub Release, no continue-on-error, the pinned Sentry CLI,
the split-debug-info paths, the upload calls, the test event step, no echoed
token or DSN, no --obfuscate, and the iOS Sentry upload staying non-fatal.
The guards were committed by earlier jobs; this only pins them. Real files: 11 PASS.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

symbols1 test: done, `tools/tests/symbols-guard-test.sh` pins the 11 Sentry symbol guards (11 PASS on the real files); open: the mutation check (remove one Play guard, expect case 1 FAIL) is not yet seen, and the script is not yet in tools/selftest.sh.

## Delete

- none
