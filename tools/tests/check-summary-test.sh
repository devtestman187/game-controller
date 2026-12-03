#!/usr/bin/env bash
# Tests the summary lines of tools/check.sh: the play-test count (the static count of test( and
# testWidgets( calls in packages/party_host/test/systest/*_test.dart, or in CHECK_SYSTEST_DIR when set;
# "count not available" when that folder is missing), and that the summary and FAIL lines name the
# newest thumbparty-check-* folder, never a path, a timestamp or the temp folder.
#
#   bash tools/tests/check-summary-test.sh
#
# Like check-failfast-test.sh: the stubs log every call and exit with STUB_FORMAT_RC or STUB_TEST_RC,
# and every case runs only format and the protocol suite, so no real test runs. Prints PASS <case> /
# FAIL <case> (with what check.sh printed) and exits 1 if any case failed.
set -u
export CHECK_CACHE=0 # the cases rerun the same stub tree with other outcomes: no result cache

cd "$(dirname "$0")/../.." || exit 2
check="$(pwd)/tools/check.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-summary-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp" # check.sh keeps its per-check logs here, removed with $tmp
mkdir -p "$TMPDIR" || exit 2

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

# report <case> <0 passed | 1 failed>: on a failure, show what check.sh printed.
report() {
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    pass "$1"
  else
    fail "$1"
    sed 's/^/    | /' "$out"
  fi
}

out="$tmp/out.txt"
last() { tail -n 1 "$out"; }
ends_with() { # <suffix>: 0 when the last line of the run ends with it
  case "$(last)" in
    *"$1") return 0 ;;
  esac
  return 1
}
clean() { # 0 when no line of the run holds the temp folder, a timestamp or an absolute path
  ! grep -qF "$tmp" "$out" && ! grep -qE '[0-9]{8}-[0-9]{6}|(^|[ (:])/|[A-Za-z]:[/\\]' "$out"
}

# The stubs, as in check-failfast-test.sh.
cat > "$tmp/stub-body.sh" <<'FIXTURE'
echo "$stub_name $*" >> "${STUB_LOG:?}"
case "${1:-}" in
  format) rc="${STUB_FORMAT_RC:-0}" ;;
  analyze) rc="${STUB_ANALYZE_RC:-0}" ;;
  *) rc="${STUB_TEST_RC:-0}"; echo "+1: All tests passed!" ;;
esac
exit "$rc"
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

# set_env [NAME=value ...]: the stub environment for the next run, then these overrides; a case
# never sees the CHECK_SYSTEST_DIR of the one before.
set_env() {
  unset CHECK_SYSTEST_DIR
  export STUB_LOG="$tmp/calls.txt" CHECK_DART="$tmp/dart" CHECK_FLUTTER="$tmp/flutter"
  export STUB_FORMAT_RC=0 STUB_TEST_RC=0
  for assignment in "$@"; do export "$assignment"; done
}

rc=0
run() { # <check.sh args>: runs check.sh on the stubs, storing rc and out
  : > "$STUB_LOG"
  rc=0
  bash "$check" "$@" > "$out" 2>&1 || rc=$?
}

# systest_count <folder>: the count the summary must print, the test( and testWidgets( call lines
# summed over the folder's *_test.dart files (counted here with grep, not by check.sh).
systest_count() {
  local f n=0
  for f in "$1"/*_test.dart; do
    [ -f "$f" ] || continue
    n=$((n + $(grep -cE '^[[:space:]]*(test|testWidgets)\(' "$f")))
  done
  echo "$n"
}
real="$(systest_count packages/party_host/test/systest)"
count_tail="Play tests (systest, static count of test( and testWidgets( calls in packages/party_host/test/systest)"

# (a) a passing run's last line ends with the static count of the real systest folder
set_env
run format protocol
if [ "$rc" = 0 ] && ends_with "$count_tail: $real."; then report "(a) passing run: the last line ends with the count of packages/party_host/test/systest" 0
else report "(a) passing run: the last line ends with the count of packages/party_host/test/systest" 1; fi

# (b) CHECK_SYSTEST_DIR: a folder with two test calls says 2; a missing folder says count not available
mkdir -p "$tmp/systest-two"
cat > "$tmp/systest-two/sample_test.dart" <<'FIXTURE'
void main() {
  test('first', () {});
  testWidgets('second', (tester) async {});
}
FIXTURE
set_env "CHECK_SYSTEST_DIR=$tmp/systest-two"
run format protocol
if [ "$rc" = 0 ] && ends_with "$count_tail: 2."; then report "(b) a folder with two test calls: the count is 2" 0
else report "(b) a folder with two test calls: the count is 2" 1; fi
set_env "CHECK_SYSTEST_DIR=$tmp/no-such-folder"
run format protocol
if [ "$rc" = 0 ] && ends_with "$count_tail: count not available."; then report "(b) a missing folder: count not available" 0
else report "(b) a missing folder: count not available" 1; fi

# (c) a failing run (stub rc 1) prints the same count in its last line
set_env STUB_TEST_RC=1
run format protocol
if [ "$rc" = 1 ] && ends_with "$count_tail: $real." && grep -qF '1 failed: protocol' "$out"; then
  report "(c) failing run: the last line ends with the same count" 0
else report "(c) failing run: the last line ends with the same count" 1; fi

# (d) no line of a passing or a failing run names the temp folder, a thumbparty-check- timestamp or a path
set_env
run format protocol
ok=0
clean || ok=1
set_env STUB_TEST_RC=1
run format protocol
clean || ok=1
report "(d) no line of a passing or failing run holds the temp folder, a timestamp or an absolute path" "$ok"

# (e) the FAIL line and the summary name the newest thumbparty-check-* folder and the suite's own log file
set_env STUB_TEST_RC=1
run format protocol
if grep -qF 'log: protocol.log in the newest thumbparty-check-* folder under the system temp dir' "$out" &&
  ends_with 'Logs: newest thumbparty-check-* folder under the system temp dir. '"$count_tail: $real."; then
  report "(e) the FAIL line names protocol.log; the summary says newest thumbparty-check-* folder" 0
else report "(e) the FAIL line names protocol.log; the summary says newest thumbparty-check-* folder" 1; fi

echo "$cases cases, $fails failed"
[ "$fails" = 0 ]
