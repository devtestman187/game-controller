#!/usr/bin/env bash
# The eighth part of newgame-groups-test.sh: the nineteenth to twenty-third groups of party files of the newgame check.
# Each group's failure, silence or zero-test answer fails the check. The shared setup (the stub, the copy, group_cases)
# is in newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups8-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases partyfiles19 partyfiles20 partyfiles21 partyfiles22 partyfiles23

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
