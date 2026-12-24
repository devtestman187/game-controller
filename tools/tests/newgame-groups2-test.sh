#!/usr/bin/env bash
# The second half of newgame-groups-test.sh: the party, race and rest groups of the newgame check. Each group's
# failure, silence or zero-test answer fails the check. The shared setup (the stub, the copy, group_cases) is in
# newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups2-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases party party2 partyfiles race race2 rest

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
