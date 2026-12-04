#!/usr/bin/env bash
# Tests tools/brief-check-workers.sh against real briefs (the other half of brief-check-workers-test.sh):
# the briefs k1, k2 and k6 of remoteshop1a2 must each FAIL as `FAIL worker <job>`. The last part prints
# the rule's hits over the other real briefs (HIT <file>:<line>): a false-hit corpus that does not fail
# the test. Shared helpers are in tools/tests/brief-check-workers-lib.sh.
#   bash tools/tests/brief-check-workers-real-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
. tools/tests/brief-check-workers-lib.sh
real_ k1 docs/briefs/m17/remoteshop1a2/k1.md
real_ k2 docs/briefs/m17/remoteshop1a2/k2.md
real_ k6 docs/briefs/m17/remoteshop1a2/k6.md
# The false-hit corpus: every brief of the four batches (not the -report or -review files, nor k1 k2 k6,
# which must fail above) runs through the rule, with fail stubbed to print the hit.
(
  fail() { n=$(printf '%s' "$*" | sed -n 's/.*do: line \([0-9]*\) .*/\1/p'); echo "HIT $CUR:$n $*"; }
  field() { sed -n "s/^$2: *//p" "$1" | head -n 1 | tr -d '\r'; }
  . tools/brief-check-workers.sh || exit 1
  for f in docs/briefs/m17/remoteshop1a2/*.md docs/briefs/m17/remoteshop1a/*.md \
    docs/briefs/m17/cityS1/*.md docs/briefs/m17/hud4c/*.md; do
    case $f in *-report.md | *-review.md | */k1.md | */k2.md | */k6.md) continue ;; esac
    CUR=$f
    workers_check "$(basename "$f" .md)" "$f"
  done
  echo "corpus: done"
) || fails=$((fails + 1))
[ "$fails" = 0 ] || exit 1
