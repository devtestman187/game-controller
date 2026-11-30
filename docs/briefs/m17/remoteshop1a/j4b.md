job: remoteshop1a j4b — symbols guard case 10 follows the patched iOS Sentry step
stop: no change to codemagic.yaml (already patched by j4's ci-patch), docs/release.md or any Dart file
read: docs/briefs/templates/COMMON.md · tools/tests/symbols-guard-test.sh:92-120 · codemagic.yaml:172-200 (the iOS Sentry step now has no ignore_failure) · docs/briefs/m17/remoteshop1a/j4-report.md
changes: symbols-guard case10 · Upload debug symbols to Sentry
model: haiku
turns: 25
expected-min: 10
tests-first: exempt a shell guard that follows a configuration already changed by j4; it fails on the base (case 10 requires ignore_failure) and passes after the edit
do:
1 In tools/tests/symbols-guard-test.sh case10 replace the last check `printf '%s\n' "$sentry_step" | grep -qF 'ignore_failure: true'` by two: the block contains `name: Upload debug symbols to Sentry`, and the step does NOT contain `ignore_failure: true` (`! printf ... | grep -qF`). Keep the other checks (join them with &&). Rename the run 10 title to "iOS TestFlight block: groups, ios symbols, Sentry upload step fails the build".
2 Run `bash tools/tests/symbols-guard-test.sh` (expect 11 cases, 0 failed) and report its last 3 lines.
allow: tools/tests/symbols-guard-test.sh
check: format
report: docs/briefs/m17/remoteshop1a/j4b-report.md
