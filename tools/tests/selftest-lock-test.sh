#!/usr/bin/env bash
# Tests tools/selftest.sh's shared default lock and SELFTEST_LOCK_WAIT (the lock-wait cases, moved out of
# selftest-test.sh so each file stays well under 60 s when run alone).
#
#   bash tools/tests/selftest-lock-test.sh
#
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
selftest="$(pwd)/tools/selftest.sh"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/selftest-lock-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

# report <case> <0 passed | 1 failed>: on a failure, show what selftest printed.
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
rc=0
last() { tail -n 1 "$out"; }

# Fixture: one passing script, so a run that gets the lock prints RESULT: ok.
pass_dir="$tmp/pass"
mkdir -p "$pass_dir"
cat > "$pass_dir/ok-test.sh" <<'FIXTURE'
#!/usr/bin/env bash
echo "PASS the fixture's case"
FIXTURE

# One default lock for all suites: with no SELFTEST_LOCK, a runner run and a rest run (as tools/check.sh starts
# them) never run together: the second is refused, or waits when SELFTEST_LOCK_WAIT is set. The default
# lock files live under .dart_tool in the repository root, so a copy of selftest.sh in a temp tree gets its own
# (the real ones may be held by the run that is running this file).
lock_dir="$tmp/locks"
mkdir -p "$lock_dir" "$tmp/copy/tools"
cp "$selftest" "$tmp/copy/tools/selftest.sh"
selftest_copy="$tmp/copy/tools/selftest.sh"
printf '#!/usr/bin/env bash\nsleep 2\necho "PASS the slow runner fixture"\n' > "$lock_dir/r-test.sh"
printf '#!/usr/bin/env bash\nsleep 2\necho "PASS the slow rest fixture"\n' > "$lock_dir/s-test.sh"
printf 'r-test.sh\n' > "$lock_dir/runner-suite.txt"
run_one="$tmp/lock-one.txt"
run_two="$tmp/lock-two.txt"
run_three="$tmp/lock-three.txt"
env -u SELFTEST_LOCK SELFTEST_SUITE=runner bash "$selftest_copy" "$lock_dir" > "$run_one" 2>&1 &
pid_one=$!
sleep 0.7
rc_three=0
env -u SELFTEST_LOCK SELFTEST_SUITE=runner bash "$selftest_copy" "$lock_dir" > "$run_three" 2>&1 || rc_three=$?
rc_two=0
env -u SELFTEST_LOCK SELFTEST_SUITE=rest bash "$selftest_copy" "$lock_dir" > "$run_two" 2>&1 || rc_two=$?
rc_one=0
wait "$pid_one" || rc_one=$?
cat "$run_one" "$run_two" "$run_three" > "$out"
if [ "$rc_one" = 0 ] && [ "$rc_two" = 3 ] && grep -qF 'another selftest.sh is running' "$run_two"; then r=0; else r=1; fi
report "runner and rest suites share one default lock: the second is refused (exit 3)" "$r"
if [ "$rc_three" = 3 ] && grep -qF 'another selftest.sh is running' "$run_three"; then r=0; else r=1; fi
report "two runs of the same suite on the default lock refuse each other (exit 3)" "$r"

# SELFTEST_LOCK_WAIT: the second copy waits for the lock and runs after the first. The fixtures log start and end
# seconds; the second's start must not be before the first's end.
stamp_dir="$tmp/stamps"
mkdir -p "$stamp_dir"
printf '#!/usr/bin/env bash\ndate +%%s > "%s/r-start"\nsleep 2\ndate +%%s > "%s/r-end"\necho "PASS r"\n' "$stamp_dir" "$stamp_dir" > "$stamp_dir/r-test.sh"
printf '#!/usr/bin/env bash\ndate +%%s > "%s/s-start"\nsleep 1\necho "PASS s"\n' "$stamp_dir" > "$stamp_dir/s-test.sh"
printf 'r-test.sh\n' > "$stamp_dir/runner-suite.txt"
wait_one="$tmp/wait-one.txt"
wait_two="$tmp/wait-two.txt"
env -u SELFTEST_LOCK SELFTEST_LOCK_WAIT=30 SELFTEST_SUITE=runner bash "$selftest_copy" "$stamp_dir" > "$wait_one" 2>&1 &
pid_one=$!
sleep 0.7
rc_two=0
env -u SELFTEST_LOCK SELFTEST_LOCK_WAIT=30 SELFTEST_SUITE=rest bash "$selftest_copy" "$stamp_dir" > "$wait_two" 2>&1 || rc_two=$?
rc_one=0
wait "$pid_one" || rc_one=$?
cat "$wait_one" "$wait_two" > "$out"
r_end="$(cat "$stamp_dir/r-end" 2> /dev/null || echo 0)"
s_start="$(cat "$stamp_dir/s-start" 2> /dev/null || echo 0)"
if [ "$rc_one" = 0 ] && [ "$rc_two" = 0 ] && grep -qF 'RESULT: ok:' "$wait_one" && grep -qF 'RESULT: ok:' "$wait_two" &&
  [ "$r_end" -gt 0 ] && [ "$s_start" -ge "$r_end" ]; then r=0; else r=1; fi
report "with SELFTEST_LOCK_WAIT a second copy waits, runs after the first ends, and both pass" "$r"

# A wait that runs out refuses like today (exit 3), after waiting about that long.
env -u SELFTEST_LOCK SELFTEST_SUITE=runner bash "$selftest_copy" "$lock_dir" > "$run_one" 2>&1 &
pid_one=$!
sleep 0.7
rc_two=0
began=$(date +%s)
env -u SELFTEST_LOCK SELFTEST_LOCK_WAIT=1 SELFTEST_SUITE=rest bash "$selftest_copy" "$lock_dir" > "$run_two" 2>&1 || rc_two=$?
waited=$(($(date +%s) - began))
wait "$pid_one" || true
cat "$run_two" > "$out"
if [ "$rc_two" = 3 ] && grep -qF 'another selftest.sh is running' "$run_two" && [ "$waited" -ge 1 ] && [ "$waited" -le 4 ]; then r=0; else r=1; fi
report "a SELFTEST_LOCK_WAIT that runs out is refused (exit 3 after ${waited}s)" "$r"

# A stale lock (dead pid) is taken at once even with a wait set.
printf '%s\n' 999999 > "$tmp/lock"
rc=0
began=$(date +%s)
SELFTEST_LOCK="$tmp/lock" SELFTEST_LOCK_WAIT=20 bash "$selftest" "$pass_dir" > "$out" 2>&1 || rc=$?
waited=$(($(date +%s) - began))
if [ "$rc" = 0 ] && last | grep -qF 'RESULT: ok:' && [ "$waited" -lt 10 ]; then r=0; else r=1; fi
report "a stale lock is taken at once even with SELFTEST_LOCK_WAIT set" "$r"
rm -f "$tmp/lock"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
