job: symbols1 script — tools/sentry-upload.sh, the one place that uploads debug files and fails loudly
stop: do not touch .github/, codemagic.yaml or app code; no network and no real sentry-cli in tests.
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/symbols1/SPEC.md (section Upload script) · tools/tests/affected-test.sh:1-30 (test style)
changes: tools/sentry-upload.sh · tools/tests/sentry-upload-test.sh
tests-first: exempt a new script has no base behavior; its test is written first anyway
turns: 60
expected-min: 30
do:
1 Tests first: write tools/tests/sentry-upload-test.sh (style of affected-test.sh: PASS/FAIL lines, exit 1 on any FAIL). It makes a temp dir with a fake `sentry-cli` script that appends its args to a log file and exits with $FAKE_RC (default 0), and runs the real script with SENTRY_CLI=<fake>. Cases: (a) one dir with 2 files: exit 0, output exactly `upload ok thumbparty-phone 2 files`, fake called once with `debug-files upload --wait --org thumbparty --project thumbparty-phone <dir>`; (b) a missing path plus one existing dir: the missing path is skipped, only the existing dir is counted and passed; (c) only missing or empty paths: exit 1, output starts `upload FAILED thumbparty-phone`, fake never called; (d) FAKE_RC=1: exit 1, `upload FAILED thumbparty-phone`; (e) SENTRY_AUTH_TOKEN unset or empty: exit 1, `upload FAILED`, fake never called; (f) the token value `tok-SECRET-123` never appears in the output of any case; (g) no project argument: exit 1.
2 Then write tools/sentry-upload.sh per SPEC (set -euo pipefail, usage `bash tools/sentry-upload.sh <project> <path>...`, SENTRY_CLI default sentry-cli, SENTRY_ORG default thumbparty). It never prints the token and never uses set -x.
3 Run `bash tools/tests/sentry-upload-test.sh`; all cases must PASS. Report in 10 lines.
allow: tools/sentry-upload.sh · tools/tests/sentry-upload-test.sh · docs/briefs/m17/symbols1/script-report.md
check: format
report: docs/briefs/m17/symbols1/script-report.md
