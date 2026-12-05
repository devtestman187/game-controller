#!/usr/bin/env bash
# Tests tools/check.sh's result cache (tools/check-cache.sh), part 2 of 6: a failed suite is never recorded;
# --no-cache and CHECK_CACHE=0 run every suite though the cache is full. Part 1 is check-cache-test.sh.
#
#   bash tools/tests/check-cache-fail-test.sh
#
# The setup (a temp git repo with stub dart and flutter) is in tools/tests/check-cache-lib.sh.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
. "$(dirname "$0")/check-cache-lib.sh"

prime # the cache holds all ten passing suites

# Case 5: a failed suite is never recorded, so the next run (same files, no failure) reruns it.
edit packages/metrics/lib/metrics.dart
set_env STUB_FAIL_SUITE=metrics
run $SUITES
if [ "$rc" = 1 ] && grep -qE '^FAIL  metrics ' "$out" && grep -qE '^1 failed: metrics ' "$out"; then r=0; else r=1; fi
report "a failing metrics suite prints FAIL and exits 1" "$r"
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "metrics" ]; then r=0; else r=1; fi
report "after a failed metrics run, the next run reruns metrics (the failure was not recorded)" "$r"

# Case 6: --no-cache and CHECK_CACHE=0 run every suite, though the cache is full.
set_env
run --no-cache $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ] && [ "$(grep -c '^CACHED ' "$out")" = 0 ]; then r=0; else r=1; fi
report "--no-cache runs all ten suites and prints no CACHED line" "$r"
set_env CHECK_CACHE=0
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ] && [ "$(grep -c '^CACHED ' "$out")" = 0 ]; then r=0; else r=1; fi
report "CHECK_CACHE=0 runs all ten suites and prints no CACHED line" "$r"

finish
