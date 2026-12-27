#!/usr/bin/env bash
# The ninth part of newgame-groups-test.sh: the twenty-fourth to twenty-ninth party file groups of the newgame check.
# Each group's failure, silence or zero-test answer fails the check. The shared setup (the stub, the copy, group_cases)
# is in newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups9-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases partyfiles24 partyfiles25 partyfiles26 partyfiles27 partyfiles28 partyfiles29

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
