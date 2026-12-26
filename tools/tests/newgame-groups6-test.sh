#!/usr/bin/env bash
# The sixth part of newgame-groups-test.sh: the sixth group of party files, the two house groups, the town group and the
# group of the model tests of the newgame check. Each group's failure, silence or zero-test answer fails the check. The shared setup (the stub, the
# copy, group_cases) is in newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups6-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases partyfiles6 house house2 town rest4

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
