#!/usr/bin/env bash
# Prints the hits of tools/brief-check-workers.sh over the real briefs (HIT <file>:<line>): a report
# of false hits to read by hand after a change to the rule. A hit does not make it fail, so it is no
# test; it exits 1 only when the rule does not load or breaks on a brief. Every brief of the four batches
# (not the -report or -review files, nor k1 k2 k6, which must fail in brief-check-workers-real-test.sh)
# runs through the rule, with fail stubbed to print the hit. Shared helpers are in
# tools/tests/brief-check-workers-lib.sh.
#   bash tools/tests/brief-check-workers-corpus.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
. tools/tests/brief-check-workers-lib.sh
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
