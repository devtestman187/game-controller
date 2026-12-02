#!/usr/bin/env bash
# Tests tools/run-wave.sh's turn_cap, which decides whether a job over its turn cap is accepted. Over the cap is more
# turns than the cap, or exactly the cap with the worker's result OVER_CAP_RC (the cap's own exit, measured in m165 t1).
# A worker that ends at its cap with any other result finished inside its allowance: it is not over the cap.
#
#   bash tools/tests/run-turn-cap-test.sh
#
# Every case works in a temp folder; the usage row is fake and cap_verify is a stub. Prints PASS <case> /
# FAIL <case> and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-turn-cap-XXXXXX")" || exit 2
tmp="$(cd "$tmp" && pwd)" # a POSIX path: usage's awk -v reads the backslashes of a Windows one as escapes
trap 'rm -rf "$tmp"' EXIT

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }
report() { # report <case> <0 passed | 1 failed>: on a failure, show the output the case left in $out
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then pass "$1"; else fail "$1"; sed 's/^/    | /' "$out"; fi
}

turn_case() { # turn_case <name> <turns> <cap> <result>: runs turn_cap for job j1 with a finished report; its notes,
  # return value and CAP_APPLIED go to $tmp/<name>.txt
  local d="$tmp/$1" rc=$4
  mkdir -p "$d/batch"
  printf 'allow: batch/j1-report.md\nturns: %s\n' "$3" > "$d/batch/j1.md"
  printf '## Summary\n\nstub report\n' > "$d/batch/j1-report.md"
  printf 'a\tb\t%s\t1200\tc\td\te\tf\tg\t%s\n' "$2" "$d/batch/j1.md" > "$d/usage.tsv"
  (
    B="$d/batch"
    FLASH_USAGE_LOG="$d/usage.tsv"
    RUN_TURN_CAP=30
    note() { echo "NOTE: $*"; }
    . "$src/tools/run-wave.sh"
    cap_verify() { return 0; } # the runner's own check passes; run-affected-test.sh covers the check itself
    eval "$(sed -n '/^usage() {/,/^}/p' "$src/tools/run-jobs.sh")"
    turn_cap j1 "$rc"
    echo "RETURN: $?"
    echo "APPLIED: $CAP_APPLIED"
  ) > "$tmp/$1.txt" 2>&1
}

# Case 1: at the cap (30 of 30) with result 0 and a report: not over, so no WARN and no note about the cap.
turn_case at_cap_clean 30 30 0
out="$tmp/at_cap_clean.txt"
if grep -qxF 'RETURN: 0' "$out" && ! grep -q 'over its cap' "$out"; then r=0; else r=1; fi
report "at the cap with result 0 is not over the cap" "$r"

# Case 2: one turn over the cap (31 of 30) with result 1 (the cap's own exit) and a finished report: accepted.
# Regression guard: passes on the old code, it pins the over-cap rule.
turn_case over_by_one 31 30 1
out="$tmp/over_by_one.txt"
if grep -qxF 'RETURN: 0' "$out" && grep -qxF 'APPLIED: 1' "$out" &&
  grep -q 'over-cap applied' "$out"; then r=0; else r=1; fi
report "one turn over the cap with result 1 and a report is over-cap applied" "$r"

# Case 3: at the cap (30 of 30) with the cap's own result 1 and a finished report: over-cap applied.
# Regression guard: passes on the old code, it pins the cap's own exit.
turn_case at_cap_exit 30 30 1
out="$tmp/at_cap_exit.txt"
if grep -qxF 'RETURN: 0' "$out" && grep -qxF 'APPLIED: 1' "$out" &&
  grep -q 'over-cap applied' "$out"; then r=0; else r=1; fi
report "at the cap with result 1 and a report is over-cap applied" "$r"

# Case 4: at the cap (30 of 30) with a result other than the cap's own exit (2): it finished inside its allowance,
# so it is not over the cap. Regression guard: passes on the old code.
turn_case at_cap_other 30 30 2
out="$tmp/at_cap_other.txt"
if grep -qxF 'RETURN: 0' "$out" && ! grep -q 'over its cap' "$out"; then r=0; else r=1; fi
report "at the cap with another result is not over the cap" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
