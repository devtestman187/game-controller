#!/usr/bin/env bash
# Tests tools/check.sh's CHECK_TEST_CONCURRENCY knob: when set to a positive whole number, every
# `flutter test` suite gets --concurrency=N; unset or empty leaves the commands as they were; a
# value that is not a positive whole number is bad input (exit 2, no suite runs); `dart test`
# suites never get the flag.
#
#   bash tools/tests/check-concurrency-test.sh
#
# The stubs log every "<command> <args>" call to STUB_LOG. Every case asks check.sh for suites
# only (never format, analyze or the tools suite), so no real test runs. Prints PASS <case> /
# FAIL <case> and exits 1 if any case failed.
set -u
export CHECK_CACHE=0 # these cases rerun the same stub tree: no result cache

cd "$(dirname "$0")/../.." || exit 2
check="$(pwd)/tools/check.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-concurrency-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp" # check.sh keeps its per-check logs here, removed with $tmp
mkdir -p "$TMPDIR" || exit 2

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

out="$tmp/out.txt"

# report <case> <0 passed | 1 failed>: on a failure, show what check.sh printed and the stub calls.
report() {
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    pass "$1"
  else
    fail "$1"
    sed 's/^/    | /' "$out"
    sed 's/^/    > /' "$STUB_LOG"
  fi
}

# The stubs: each logs "<command> <args>" and prints a suite's last line so check.sh counts it.
cat > "$tmp/stub-body.sh" <<'FIXTURE'
echo "$stub_name $*" >> "${STUB_LOG:?}"
echo "+1: All tests passed!"
exit 0
FIXTURE
cat > "$tmp/dart" <<'FIXTURE'
#!/usr/bin/env bash
stub_name=dart
. "$(dirname "$0")/stub-body.sh"
FIXTURE
cat > "$tmp/flutter" <<'FIXTURE'
#!/usr/bin/env bash
stub_name=flutter
. "$(dirname "$0")/stub-body.sh"
FIXTURE
chmod +x "$tmp/dart" "$tmp/flutter"

# set_env [NAME=value ...]: the stub environment for the next run, then these overrides
# (CHECK_TEST_CONCURRENCY is unset unless the case names it).
set_env() {
  unset CHECK_TEST_CONCURRENCY
  export STUB_LOG="$tmp/calls.txt" CHECK_DART="$tmp/dart" CHECK_FLUTTER="$tmp/flutter"
  for assignment in "$@"; do export "$assignment"; done
}

rc=0
run() { # <check.sh args>: runs check.sh on the stubs, storing rc and out
  : > "$STUB_LOG"
  rc=0
  bash "$check" "$@" > "$out" 2>&1 || rc=$?
}
total() { grep -cE '^(dart|flutter) test' "$STUB_LOG" 2> /dev/null; }
with_flag() { grep -cE '^(dart|flutter) test.*--concurrency' "$STUB_LOG" 2> /dev/null; }

set_env CHECK_TEST_CONCURRENCY=3
run kit arena
if [ "$rc" = 0 ] && [ "$(total)" = 2 ] && [ "$(with_flag)" = 2 ] &&
  [ "$(grep -cxF 'flutter test --concurrency=3' "$STUB_LOG")" = 2 ]; then r=0; else r=1; fi
report "CHECK_TEST_CONCURRENCY=3: every flutter test call gets --concurrency=3" "$r"

set_env
run kit arena
if [ "$rc" = 0 ] && [ "$(total)" = 2 ] && [ "$(with_flag)" = 0 ] &&
  [ "$(grep -cxF 'flutter test' "$STUB_LOG")" = 2 ]; then r=0; else r=1; fi
report "unset: the flutter test calls carry no --concurrency" "$r"

set_env CHECK_TEST_CONCURRENCY=
run kit arena
if [ "$rc" = 0 ] && [ "$(total)" = 2 ] && [ "$(with_flag)" = 0 ] &&
  [ "$(grep -cxF 'flutter test' "$STUB_LOG")" = 2 ]; then r=0; else r=1; fi
report "empty: the flutter test calls carry no --concurrency" "$r"

set_env CHECK_TEST_CONCURRENCY=3
run protocol connection metrics
if [ "$rc" = 0 ] && [ "$(total)" = 3 ] && [ "$(with_flag)" = 0 ] &&
  [ "$(grep -cxF 'dart test' "$STUB_LOG")" = 3 ]; then r=0; else r=1; fi
report "dart test suites never get --concurrency" "$r"

for bad in 0 abc -2 1.5; do
  set_env CHECK_TEST_CONCURRENCY="$bad"
  run kit arena
  if [ "$rc" = 2 ] && grep -qF 'CHECK_TEST_CONCURRENCY must be a whole number of at least 1' "$out" &&
    [ ! -s "$STUB_LOG" ]; then r=0; else r=1; fi
  report "CHECK_TEST_CONCURRENCY=$bad is bad input (exit 2, no suite runs)" "$r"
done

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
