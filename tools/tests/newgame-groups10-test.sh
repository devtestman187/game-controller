#!/usr/bin/env bash
# The tenth part of newgame-groups-test.sh: the last two party file groups and the new rally,
# shape and other groups of the newgame check.
# Each group's failure, silence or zero-test answer fails the check. The shared setup (the stub, the copy, group_cases)
# is in newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups10-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases partyfiles30 partyfiles31 rally3 shape3 rest5 rest6

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
