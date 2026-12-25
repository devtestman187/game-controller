#!/usr/bin/env bash
# The third part of newgame-groups-test.sh: six of the seven test_race_ groups of the newgame check (the last is in
# newgame-groups-test.sh). Each group's failure, silence or zero-test answer fails the check. The shared setup (the
# stub, the copy, group_cases) is in newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups3-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases race race2 race3 race4 party party2

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
