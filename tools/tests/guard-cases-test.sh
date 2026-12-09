#!/usr/bin/env bash
# Runs the Claude Code guard hook's case table (the guard-cases.sh next to guard.sh) as part of the
# check. Fails if the table exits non-zero, prints any FAIL row, or prints no PASS rows at all.
# The table needs a working python; without one this test fails instead of passing on nothing.
#
#   bash tools/tests/guard-cases-test.sh
#
# Prints the table's FAIL rows, a one-line summary, and exits 1 on failure.
set -u

cd "$(dirname "$0")/../.." || exit 2
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/guardcases-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

if ! python -c 1 >/dev/null 2>&1; then
  echo "FAIL guard-cases: no working python"
  exit 1
fi

# 12 rows at a time keeps the table (about 220 rows after guard3) under the check's 120 s limit;
# at the table's default of 4 it took about 170 s.
GUARD_CASES_JOBS="${GUARD_CASES_JOBS:-12}" bash tools/claude-hooks/guard-cases.sh >"$tmp/out" 2>&1
rc=$?
passes="$(grep -c '^PASS' "$tmp/out")"
fails="$(grep -c '^FAIL' "$tmp/out")"

grep '^FAIL' "$tmp/out"
echo "guard-cases: $passes rows passed"

if [ "$rc" -ne 0 ] || [ "$fails" -gt 0 ] || [ "$passes" -eq 0 ]; then
  echo "FAIL guard-cases: exit $rc, $fails FAIL rows, $passes PASS rows"
  exit 1
fi
exit 0
