#!/usr/bin/env bash
# Tests tools/check.sh's result cache (tools/check-cache.sh), part 3 of 4: a changed pubspec.lock or
# tools/check.sh reruns every suite; a missing cache file is ignored and written again.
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

# Case 9: a missing cache file is ignored: every suite runs, and the file is written again.
set_env
run $SUITES
rm -f "$cache"
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ] && [ "$(cache_rows)" = 10 ]; then r=0; else r=1; fi
report "a missing cache file is ignored: all ten suites run and the file is written again" "$r"

finish
