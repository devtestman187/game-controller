#!/usr/bin/env bash
# The fifth part of newgame-groups-test.sh: the eighth and ninth groups of party files and the four groups of the
# whole-evening party tests (test_party_evening). Each group's failure, silence or zero-test answer fails the check. The shared setup
# (the stub, the copy, group_cases) is in newgame-check-lib.sh.
#
#   bash tools/tests/newgame-groups5-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

group_cases partyfiles8 partyfiles9 partyfiles10 partyfiles11 partyfiles12 partyfiles13

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
