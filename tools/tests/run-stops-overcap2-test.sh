#!/usr/bin/env bash
# Part 5 of 5 of the run-stops tests (part 1 is run-stops-test.sh; the shared setup is run-stops-lib.sh):
#   the other worker exit codes over the cap (m165 t1), a result-1 job with no usage row, and head-to-head arms
#   (m165 t2, `apply: no`)
#
#   bash tools/tests/run-stops-overcap2-test.sh
. "$(dirname "$0")/run-stops-lib.sh"

# 8b (cont.). Only the measured cap exit code (1) auto-applies: any other worker result over the cap is parked.
for orc in 2 124 137; do
  fixture "ocrc$orc"
  brief "ocr$orc" "turns: 5" "stub-write: src/app.dart" "stub-rc: $orc"
  waves "ocr$orc"; row "ocr$orc" 8 60
  run_jobs
  if [ "$rc" = 1 ] && ! done_has "ocr$orc" && ! logged "over-cap applied"; then r=0; else r=1; fi
  report "an over-cap job with worker result $orc (not the measured cap code 1) is parked (exit $rc)" "$r"
done
fixture ocnorow
brief ocn "turns: 5" "stub-write: src/app.dart" "stub-rc: 1"
waves ocn
run_jobs
if [ "$rc" = 1 ] && ! done_has ocn && ! logged "over-cap applied"; then r=0; else r=1; fi
report "a result-1 job with no usage row is parked: no row, no over-cap apply (exit $rc)" "$r"

# 8c. m165 t2, head-to-head arms (`apply: no`): the worktree is kept, nothing is committed or parked, run.log says
#     `kept <tree>`, the sibling arm and a normal job of the wave are unaffected, and a restart does not run an arm again.
fixture h2h
brief ha "apply: no" "stub-kept: yes" "stub-noreport: yes" "turns: 5"
brief hb "apply: no" "stub-kept: yes" "stub-noreport: yes" "turns: 5" "stub-rc: 1"
brief hn "stub-write: src/app.dart"
waves "ha hb hn"; row ha 9 60; row hb 9 60; row hn 2 60
mkdir -p "$STUB_TREE"
run_jobs
if [ "$rc" = 0 ] && logged "job ha kept $STUB_TREE (apply: no; worker result 0" && logged "job hb kept $STUB_TREE (apply: no; worker result 1" &&
  done_has hn && ! done_has ha && ! done_has hb && ! logged "(parked" && ! logged "over its cap"; then r=0; else r=1; fi
report "apply: no arms are kept (even over their cap or nonzero), not committed or parked; a normal job of the wave is committed (exit $rc)" "$r"
n1=$(wc -l < "$STUB_MARK")
run_jobs
if [ "$(wc -l < "$STUB_MARK")" = "$n1" ] && logged "skip ha (kept: apply: no arm already ran)"; then r=0; else r=1; fi
report "a restart skips the arms already kept (kept.txt)" "$r"

finish
