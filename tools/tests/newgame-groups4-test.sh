#!/usr/bin/env bash
# The fourth part of newgame-groups-test.sh: the rally, shape and rest groups of the newgame check. Each group's
# failure, silence or zero-test answer fails the check. The shared setup (the stub, the copy, group_cases) is in
# newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups4-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases rally rally2 shape shape2 rest rest2 rest3

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
