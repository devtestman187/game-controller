# The temp folder, the report lines and the dart and flutter stand-ins of the tests of tools/check.sh: sourced by
# check-cache-lib.sh, check-par-test.sh, check-failfast-test.sh, check-concurrency-test.sh, check-summary-test.sh and
# check-pubget-test.sh, never run on its own. It is not named *-test.sh, so tools/selftest.sh does not run it.
#
# A caller gets: src (the repository root, also the current folder), tmp (removed at the end), out (what check.sh
# printed), report, finish, fresh_stubs, run_check, rc and the two stubs $tmp/dart and $tmp/flutter.
# A stub logs its call to STUB_LOG: "<command> <args>", or "<folder> <args>" with STUB_SAYS=folder. What it answers:
#   STUB_FORMAT_RC, STUB_ANALYZE_RC, STUB_TEST_RC   the exit code of a format, analyze or test call (0)
#   STUB_FAIL_SUITE   the folder whose test call fails, with a failing suite's last lines
#   STUB_HANG_SUITE   the folder whose test call does not end
#   STUB_SLEEP        the seconds a test call takes (none)
#   STUB_SPAN_LOG     a file for the start and end of each test call: "S|E <folder> <nanoseconds>"
set -u

cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp" # check.sh keeps its per-check logs here, removed with $tmp
mkdir -p "$TMPDIR" || exit 2
out="$tmp/out.txt"

fails=0
cases=0
# report <case> <0 passed | 1 failed>: on a failure, show what check.sh printed and the stubs' calls.
report() {
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    sed 's/^/    | /' "$out"
    [ ! -s "${STUB_LOG:-}" ] || sed 's/^/    > /' "$STUB_LOG"
  fi
}

# finish: the RESULT line and the exit code, as the last line of a test file.
finish() {
  if [ "$fails" -gt 0 ]; then
    echo "RESULT: FAILED: $fails of $cases case(s) failed"
    exit 1
  fi
  echo "RESULT: ok: $cases case(s) passed"
  exit 0
}

cat > "$tmp/stub-body.sh" << 'FIXTURE'
folder="${PWD##*/}"
if [ "${STUB_SAYS:-command}" = folder ]; then echo "$folder $*"; else echo "${0##*/} $*"; fi >> "${STUB_LOG:?}"
case "${1:-}" in
  format) exit "${STUB_FORMAT_RC:-0}" ;;
  analyze) exit "${STUB_ANALYZE_RC:-0}" ;;
  pub) exit 0 ;; # a fresh worktree has no packages yet, so check.sh gets them first
esac
[ "$folder" != "${STUB_HANG_SUITE:-}" ] || sleep 120
[ -z "${STUB_SPAN_LOG:-}" ] || echo "S $folder $(date +%s%N)" >> "$STUB_SPAN_LOG"
[ -z "${STUB_SLEEP:-}" ] || sleep "$STUB_SLEEP"
[ -z "${STUB_SPAN_LOG:-}" ] || echo "E $folder $(date +%s%N)" >> "$STUB_SPAN_LOG"
if [ "$folder" = "${STUB_FAIL_SUITE:-}" ]; then
  echo "+1 -1: Some tests failed."
  echo "  Expected: the stub's rule"
  exit 1
fi
echo "+1: All tests passed!"
exit "${STUB_TEST_RC:-0}"
FIXTURE
for tool in dart flutter; do
  printf '#!/usr/bin/env bash\n. "${0%%/*}/stub-body.sh"\n' > "$tmp/$tool"
  chmod +x "$tmp/$tool"
done

# fresh_stubs [NAME=value ...]: the stubs and no setting of the case before, then these settings.
fresh_stubs() {
  unset STUB_FORMAT_RC STUB_ANALYZE_RC STUB_TEST_RC STUB_FAIL_SUITE STUB_HANG_SUITE STUB_SLEEP STUB_SPAN_LOG
  unset CHECK_JOBS CHECK_FAIL_FAST CHECK_SKIP CHECK_HEARTBEAT_S CHECK_TEST_CONCURRENCY CHECK_SYSTEST_DIR
  export STUB_LOG="$tmp/calls.txt" CHECK_DART="$tmp/dart" CHECK_FLUTTER="$tmp/flutter"
  local setting
  for setting in "$@"; do export "${setting?}"; done
}

rc=0
run_check() { # run_check <check.sh> <args>: runs it on the stubs, its exit code in rc and its output in $out
  : > "$STUB_LOG"
  rc=0
  bash "$@" > "$out" 2>&1 || rc=$?
}
