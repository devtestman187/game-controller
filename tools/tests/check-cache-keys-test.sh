#!/usr/bin/env bash
# Tests tools/check.sh's result cache (tools/check-cache.sh), part 3 of 6: a changed pubspec.lock or
# tools/check.sh reruns every suite.
# Part 1 is check-cache-test.sh.
#
#   bash tools/tests/check-cache-keys-test.sh
#
# The setup (a temp git repo with stub dart and flutter) is in tools/tests/check-cache-lib.sh.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
. "$(dirname "$0")/check-cache-lib.sh"

# Case 7: a changed pubspec.lock or tools/check.sh reruns every suite.
set_env
run $SUITES
edit pubspec.lock
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ]; then r=0; else r=1; fi
report "a changed pubspec.lock reruns all ten suites" "$r"
set_env
run $SUITES
edit tools/check.sh
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ]; then r=0; else r=1; fi
report "a changed tools/check.sh reruns all ten suites" "$r"

# Case 8: a change under packages/party_host, a board lib the look lint reads, reruns look (and host).
prime
edit packages/party_host/lib/party_host.dart
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "host look" ]; then r=0; else r=1; fi
report "a change under the look lint's board lib party_host reruns the look suite" "$r"

finish
