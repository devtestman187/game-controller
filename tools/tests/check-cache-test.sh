#!/usr/bin/env bash
# Tests tools/check.sh's result cache (tools/check-cache.sh), part 1 of 6: a second run skips every suite whose
# inputs are unchanged since a passing run; a changed package reruns that suite and the suites that depend on it.
# The other parts: check-cache-fail-test.sh (a failed suite is never recorded; --no-cache and CHECK_CACHE=0 run
# everything), check-cache-keys-test.sh (a changed pubspec.lock or tools/check.sh reruns all),
# check-cache-missing-test.sh (a missing cache file is ignored) and check-cache-par-test.sh (a corrupt cache file
# is ignored; -j 4 records and skips alike) and check-cache-rename-test.sh (a rename reruns the suite).
#
#   bash tools/tests/check-cache-test.sh
#
# The setup (a temp git repo with stub dart and flutter) is in tools/tests/check-cache-lib.sh.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
. "$(dirname "$0")/check-cache-lib.sh"

# Case 1: a first run with no cache file runs all ten suites and records each one.
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ] && [ "$(cache_rows)" = 10 ]; then r=0; else r=1; fi
report "a first run with no cache file runs all ten suites and records ten passing rows" "$r"

# Case 2: a second run skips every suite: CACHED lines, exit 0, no test stub called.
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(cached)" = "$ALL" ] && [ "$(calls)" = 0 ] && grep -qE '^CACHED  protocol +\(passed [0-9]+s ago\)$' "$out" &&
  grep -q '^All checks passed (.*10 cached)' "$out"; then r=0; else r=1; fi
report "a second run prints ten CACHED lines, calls no stub, and exits 0" "$r"

# Case 3: a change in an unrelated package (toy_look) reruns that suite and nothing else.
edit packages/toy_look/lib/toy_look.dart
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "look" ] && [ "$(cached)" = "arena connection host kit metrics phone protocol puzzle tv" ]; then
  r=0
else
  r=1
fi
report "an edit in packages/toy_look reruns look only; the other nine are CACHED" "$r"

# Case 4: a change in protocol reruns protocol and its dependents (connection, kit, host, arena) only.
edit packages/protocol/lib/protocol.dart
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "arena connection host kit protocol" ] && [ "$(cached)" = "look metrics phone puzzle tv" ] &&
  [ "$(calls)" = 5 ]; then
  r=0
else
  r=1
fi
report "an edit in packages/protocol reruns protocol, connection, kit, host and arena (five stub calls)" "$r"

finish
