#!/usr/bin/env bash
# The seventh part of newgame-groups-test.sh: the fourteenth to eighteenth groups of party files of the newgame check.
# Each group's failure, silence or zero-test answer fails the check. The shared setup (the stub, the copy, group_cases)
# is in newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups7-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases partyfiles14 partyfiles15 partyfiles16 partyfiles17 partyfiles18

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
