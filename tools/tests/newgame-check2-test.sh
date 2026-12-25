#!/usr/bin/env bash
# The second part of newgame-check-test.sh (the skip rules after a pass, failures, a stopped script, -j and line ends),
# as its own script so each part stays inside its 120 s limit.
#
#   bash tools/tests/newgame-check2-test.sh
NEWGAME_CHECK_PART=2 exec bash "$(dirname "$0")/newgame-check-test.sh"
