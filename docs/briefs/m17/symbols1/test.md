job: symbols1 test — tools/tests/symbols-guard-test.sh greps the workflow and Codemagic file for the guards
stop: edit no other file; the guards it pins are already in the base of this job.
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/symbols1/SPEC.md (section Guards) · tools/tests/affected-test.sh:1-30 (style)
changes: tools/tests/symbols-guard-test.sh
tests-first: exempt the guards it pins were committed by earlier jobs of this batch
turns: 45
expected-min: 25
do:
1 Write tools/tests/symbols-guard-test.sh (PASS/FAIL per case, exit 1 on any FAIL; reads $1 default .github/workflows/release.yml and $2 default codemagic.yaml with grep/awk, no network). Cases: (1) the two `Upload ... to Google Play` steps each have an `if:` containing `github.event_name != 'workflow_dispatch'`; (2) the GitHub Release step `if:` is `startsWith(github.ref, 'refs/tags/')` and does not mention workflow_dispatch; (3) release.yml has no `continue-on-error`; (4) it has `SENTRY_CLI_VERSION:` with an exact x.y.z; (5) `--split-debug-info=build/symbols/android` appears twice and `build/symbols/windows` once; (6) `tools/sentry-upload.sh thumbparty-phone` once and `tools/sentry-upload.sh thumbparty-tv` twice (Android, Windows); (7) the test event step has an `if:` with `workflow_dispatch`, uses `symbols-test-${{ github.run_id }}` and prints `test event sent`; (8) no `echo` line in either file contains SENTRY_AUTH_TOKEN, DSN_PHONE or DSN_TV, except the `::add-mask::` line; (9) `--obfuscate` is in neither file; (10) in codemagic.yaml the ios-testflight block lists `- firestore` and `- sentry` under groups, has `--split-debug-info=build/symbols/ios`, and its Sentry upload step has `ignore_failure: true`; (11) .github/workflows/ios-fallback.yml has no `sentry` text (case-insensitive). Print the failed case numbers.
2 Run `bash tools/tests/symbols-guard-test.sh`; all must PASS. Mutation check: copy release.yml to a temp file, delete the guard from one Play `if:`, run the script on the copy (first argument) and show that case 1 FAILS. Report in 10 lines.
allow: tools/tests/symbols-guard-test.sh · docs/briefs/m17/symbols1/test-report.md
check: format
report: docs/briefs/m17/symbols1/test-report.md
