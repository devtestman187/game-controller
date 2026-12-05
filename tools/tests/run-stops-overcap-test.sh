#!/usr/bin/env bash
# Part 4 of 5 of the run-stops tests (part 1 is run-stops-test.sh; the shared setup is run-stops-lib.sh):
#   over-cap auto-apply (tune4 T3) and the exact cap (m165 t1): a job over its cap whose worker ended with result 1
#   and whose checks are green is applied; a failing result 5, a failing runner check and a job under its cap are parked
#
#   bash tools/tests/run-stops-overcap-test.sh
. "$(dirname "$0")/run-stops-lib.sh"

# 8. tune4 T3, over-cap auto-apply: a job over its cap whose worker ended nonzero (result 1: the turn cap), whose own
#    checks are green and whose report has a Summary is applied ("over-cap applied"); a failing result 5 is still parked.
fixture overcap
brief oc "turns: 5" "stub-write: src/app.dart" "stub-rc: 1"
waves oc; row oc 8 60
run_jobs
if [ "$rc" = 0 ] && done_has oc && logged "over-cap applied: job oc used 8 turns, over its cap of 5" && logged "committed oc"; then r=0; else r=1; fi
report "an over-cap job (worker result 1) with green checks and a finished report is applied, not parked (exit $rc)" "$r"
fixture overcap5
brief oc5 "turns: 5" "stub-write: src/app.dart" "stub-rc: 5"
waves oc5; row oc5 8 60
run_jobs
if [ "$rc" = 1 ] && ! done_has oc5 && ! logged "over-cap applied"; then r=0; else r=1; fi
report "an over-cap job with worker result 5 (a failed check) is still parked (exit $rc)" "$r"
fixture overcapbad
brief ocb "turns: 5" "stub-write: src/app.dart" "stub-rc: 1"
waves ocb; row ocb 8 60
STUB_CONTENT=BROKEN run_jobs
if [ "$rc" = 1 ] && ! done_has ocb && ! logged "over-cap applied"; then r=0; else r=1; fi
report "an over-cap job with a failing runner check is parked even with a report (exit $rc)" "$r"

# 8b. m165 t1: only the measured cap exit code (1) auto-applies, and a worker AT its cap counts (turns >= cap, was >).
fixture ocat
brief oca "turns: 5" "stub-write: src/app.dart" "stub-rc: 1"
waves oca; row oca 5 60
run_jobs
if [ "$rc" = 0 ] && done_has oca && logged "over-cap applied: job oca used 5 turns, over its cap of 5"; then r=0; else r=1; fi
report "a worker with result 1 at exactly its turn cap (5 of 5) is applied when green (turns >= cap) (exit $rc)" "$r"
fixture ocunder
brief ocu "turns: 5" "stub-write: src/app.dart" "stub-rc: 1"
waves ocu; row ocu 4 60
run_jobs
if [ "$rc" = 1 ] && ! done_has ocu && ! logged "over-cap applied"; then r=0; else r=1; fi
report "a result-1 worker under its cap (4 of 5) is parked, not applied (exit $rc)" "$r"

finish
