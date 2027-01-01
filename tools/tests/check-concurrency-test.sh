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

. "$(dirname "$0")/check-stub-lib.sh"
# The heavy lock lives under $tmp too: never wait on (or take) the real machine lock.
export MACHINE_LOCK_DIR="$tmp/locks/heavy" MACHINE_LOCK_POLL_S=1
unset MACHINE_LOCK_SKIP MACHINE_LOCK_OWNER MACHINE_LOCK_MAX_S CHECK_LOCK_MAX_S CHECK_MAX_S

set_env() { fresh_stubs "$@"; }
run() { run_check "$src/tools/check.sh" "$@"; }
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

# The heavy lock (S3): the wall clock starts after the wait, the wait is bounded, the lock is freed on exit.
# A fake holder is a background sleep whose pid sits in a lock dir under $tmp (never the real lock).
hold_lock() { # hold_lock <seconds>: a fake holder keeps the lock that long; sets holder_pid
  mkdir -p "$tmp/locks" && mkdir "$MACHINE_LOCK_DIR" || return 1
  sleep "$1" > /dev/null 2>&1 &
  holder_pid=$!
  echo "$holder_pid" > "$MACHINE_LOCK_DIR/pid"
  echo "fakeholder since 00:00:00 in /fake" > "$MACHINE_LOCK_DIR/info"
}
drop_holder() { kill "$holder_pid" 2> /dev/null; rm -rf "$MACHINE_LOCK_DIR"; }

# Case: the wall limit (10 s) is shorter than the wait (12 s); the check must still run and pass.
# The guard limit is armed after the lock, so it covers the two stub suites and the summary only.
set_env CHECK_MAX_S=10
hold_lock 12
run kit arena
if [ "$rc" = 0 ] && [ "$(total)" = 2 ] && grep -qF 'got the lock after' "$out" &&
  ! grep -qF 'TIMEOUT' "$out"; then r=0; else r=1; fi
drop_holder
report "the wall clock starts after the lock wait (10 s limit, 12 s wait, check passes)" "$r"
unset CHECK_MAX_S

# Case: a lock held past CHECK_LOCK_MAX_S: the waited line and exit 1, no suite runs, the holder's lock stays.
# CHECK_MAX_S=8 only keeps today's order from waiting the default 20 minutes.
set_env CHECK_LOCK_MAX_S=2 CHECK_MAX_S=8
hold_lock 30
run kit arena
if [ "$rc" = 1 ] && grep -qE 'FAIL check: waited 2s for the heavy lock held by fakeholder since 00:00:00 in /fake' "$out" &&
  [ ! -s "$STUB_LOG" ] && [ -d "$MACHINE_LOCK_DIR" ]; then r=0; else r=1; fi
drop_holder
report "a lock held past CHECK_LOCK_MAX_S: waited line, exit 1, no suite, holder's lock kept" "$r"
unset CHECK_LOCK_MAX_S CHECK_MAX_S

# Case: after a normal run the lock dir is gone.
set_env
run kit arena
if [ "$rc" = 0 ] && [ ! -e "$MACHINE_LOCK_DIR" ]; then r=0; else r=1; fi
report "the lock dir is gone after the check exits" "$r"

finish
