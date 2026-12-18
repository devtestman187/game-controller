#!/usr/bin/env bash
# Tests tools/check.sh's result cache (tools/check-cache.sh), part 5 of 6: a corrupt cache file is ignored and
# rewritten (case 8); -j 4 records its passing suites, and the next -j 4 run skips every one of them (case 10);
# a -j 4 run killed by its wall cap keeps the rows of the suites that passed before the kill (case 11).
# Part 1 is check-cache-test.sh.
#
#   bash tools/tests/check-cache-par-test.sh
#
# The setup (a temp git repo with stub dart and flutter) is in tools/tests/check-cache-lib.sh.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
. "$(dirname "$0")/check-cache-lib.sh"

# Case 8: a corrupt cache file is ignored: every suite runs, exit 0, and the next run skips them again.
set_env
run $SUITES
printf 'garbage\n\tno key\nprotocol\tnot-a-key\t12\n' > "$cache"
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ]; then r=0; else r=1; fi
report "a corrupt cache file is ignored and all ten suites run" "$r"
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(cached)" = "$ALL" ]; then r=0; else r=1; fi
report "after a corrupt cache file is rewritten, the next run skips all ten suites" "$r"

# Case 10: -j 4 records its passing suites, and the next -j 4 run skips every one of them.
rm -f "$cache"
set_env
run -j 4 $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "$ALL" ] && [ "$(cache_rows)" = 10 ]; then r=0; else r=1; fi
report "-j 4 runs all ten suites and records ten passing rows" "$r"
set_env
run -j 4 $SUITES
if [ "$rc" = 0 ] && [ "$(cached)" = "$ALL" ] && [ "$(calls)" = 0 ]; then r=0; else r=1; fi
report "a second -j 4 run skips all ten suites and calls no stub" "$r"

# Case 11: a -j 4 run stopped by its wall cap (CHECK_MAX_S) keeps the rows of the suites that passed before the
# kill: protocol hangs, the other nine pass, the run exits non-zero, and no protocol row is written.
rm -f "$cache"
set_env CHECK_MAX_S=20 STUB_HANG_SUITE=protocol
run -j 4 $SUITES
if [ "$rc" != 0 ] && grep -q TIMEOUT "$out" && [ -s "$cache" ] && [ "$(cache_rows)" -ge 1 ] && ! grep -qE "^protocol"$'\t' "$cache" 2> /dev/null; then r=0; else r=1; fi
report "a -j 4 run stopped by the wall cap keeps the rows of the suites that passed, and exits non-zero" "$r"

finish
