#!/usr/bin/env bash
# Tests tools/brief-check-workers.sh against real briefs: the briefs k1, k2 and k6 of remoteshop1a2 must
# each FAIL as `FAIL worker <job>`. The false-hit corpus is in brief-check-workers-corpus-test.sh, the
# synthetic rows in brief-check-workers-test.sh and brief-check-workers-paths-test.sh. Shared helpers are
# in tools/tests/brief-check-workers-lib.sh.
#   bash tools/tests/brief-check-workers-real-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
. tools/tests/brief-check-workers-lib.sh
real_ k1 docs/briefs/m17/remoteshop1a2/k1.md
real_ k2 docs/briefs/m17/remoteshop1a2/k2.md
real_ k6 docs/briefs/m17/remoteshop1a2/k6.md
[ "$fails" = 0 ] || exit 1
