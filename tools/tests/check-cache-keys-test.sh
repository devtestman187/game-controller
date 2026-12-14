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

# Case 9: a change under packages/rally_game, the other board lib the look lint reads, reruns look (rally has no
# dependents in this copy, so look alone).
mk_pkg packages/rally_game
prime
edit packages/rally_game/lib/rally_game.dart
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "look" ]; then r=0; else r=1; fi
report "a change under the look lint's board lib rally_game reruns the look suite" "$r"

# Case 10: a change under docs/briefs/m17/m17prep, a folder the host and phone tests read, reruns host and phone only.
mkdir -p "$repo/docs/briefs/m17/m17prep"
echo "# night" > "$repo/docs/briefs/m17/m17prep/night.md"
prime
edit docs/briefs/m17/m17prep/night.md
set_env
run $SUITES
if [ "$rc" = 0 ] && [ "$(ran)" = "host phone" ]; then r=0; else r=1; fi
report "a change under docs/briefs/m17/m17prep reruns the host and phone suites only" "$r"

finish
