#!/usr/bin/env bash
# Tests the names-list part of the privacy scan (tools/githooks/privacy-scan.sh): a missing or empty
# names list must warn (and still exit 0 on clean text), a listed name must be a hit (exit 1), and
# clean text with a good list must pass without a warning.
#
#   bash tools/tests/privacy-scan-test.sh [path to the privacy-scan.sh under test]
#
# Prints PASS <case> / FAIL <case> (captured output indented) and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
scan="${1:-tools/githooks/privacy-scan.sh}"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/privscan-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
# run <names file> <input text>: sets rc; stdout in $tmp/out, stderr in $tmp/err.
run() {
  printf '%s\n' "$2" | PRIVACY_NAMES="$1" bash "$scan" >"$tmp/out" 2>"$tmp/err"
  rc=$?
}
# verdict <case> <ok 0/1>: prints PASS or FAIL plus the captured output.
verdict() {
  if [ "$2" = 1 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1 (exit $rc)"
    sed 's/^/    out: /' "$tmp/out"
    sed 's/^/    err: /' "$tmp/err"
    fails=$((fails + 1))
  fi
}
has_warning() { grep -qi 'warning' "$tmp/err"; }

run "$tmp/no-such-list.txt" "hello world"
ok=0; [ "$rc" = 0 ] && has_warning && ok=1
verdict missing-list "$ok"

: >"$tmp/empty.txt"
run "$tmp/empty.txt" "hello world"
ok=0; [ "$rc" = 0 ] && has_warning && ok=1
verdict empty-list "$ok"

printf '%s\n' "Zorvex Quillam" >"$tmp/names.txt"
run "$tmp/names.txt" "met zorvex quillam today"
ok=0; [ "$rc" = 1 ] && ok=1
verdict name-hit "$ok"

run "$tmp/names.txt" "hello world"
ok=0; [ "$rc" = 0 ] && ! has_warning && ok=1
verdict clean-with-list "$ok"

[ "$fails" = 0 ] || exit 1
exit 0
