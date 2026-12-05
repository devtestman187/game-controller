#!/usr/bin/env bash
# Reproduces the stop classes of docs/briefs/m16/wave2-789/run.log (tune3 job 1), so the tooling fixes
# of jobs 2-7 have a test that failed first. The file is split into five so each finishes under 120 s; the
# shared setup is tools/tests/run-stops-lib.sh. This part (1 of 5):
#   rc4-churn-over-cap   a job whose own run ended with result 4 (only generated churn outside its list)
#                        and that is over its turn cap: the churn is dropped first, then it is accepted
#                        (it was parked: n9b1, n8c, n8b2, f4)
#   over-cap-verified    a job over its cap with result 0 and a report is accepted only after the runner's
#                        own format/analyze (the brief's check: line) passes; an incomplete one is parked (f2)
#   parked-diff-out      a parked job's files leave the tree and are saved as a patch, so the combined check of
#                        its siblings does not fail on them (n8b3, n8e2, n8e3)
# The others: run-stops-pause-test.sh (pause-restart, resumed-turns, waiter-fresh-start), run-stops-hung-test.sh
# (hung-job guard, phase lines, review stub, stdin), run-stops-overcap-test.sh and run-stops-overcap2-test.sh
# (over-cap auto-apply, head-to-head arms).
#
#   bash tools/tests/run-stops-test.sh
. "$(dirname "$0")/run-stops-lib.sh"

# 1. rc-4 churn on a job over its cap: the churn is dropped, the job's own file applied, and the job accepted.
fixture rc4cap
brief churny "turns: 5" "stub-outside: yes"
waves churny; row churny 8 60
cp -r "$repo" "$STUB_TREE" && printf 'changed\n' > "$STUB_TREE/src/app.dart" &&
  printf 'regen\n' > "$STUB_TREE/tv_test_app/windows/flutter/generated_plugins.cmake"
run_jobs
if [ "$rc" = 0 ] && done_has churny && logged "committed churny" && ! logged "(parked" && grep -q changed "$repo/src/app.dart"; then r=0; else r=1; fi
report "rc-4 churn is handled before the turn cap: a job over its cap with only generated churn outside is accepted (exit 0)" "$r"

# 2. The same job under its cap (regression: this already worked).
fixture rc4under
brief churny "turns: 50" "stub-outside: yes"
waves churny; row churny 8 60
cp -r "$repo" "$STUB_TREE" && printf 'changed\n' > "$STUB_TREE/src/app.dart"
run_jobs
if [ "$rc" = 0 ] && done_has churny; then r=0; else r=1; fi
report "rc-4 churn under the cap is accepted (exit 0)" "$r"

# 3. Over the cap with result 0 and a report: the runner checks it itself (check: format analyze), and an
#    incomplete job (its own run left a broken tree) is parked, while its clean sibling is committed.
fixture capverify
brief bad "turns: 5" "stub-write: src/app.dart"
printf 'allow: src/good.txt · %s/good-report.md\nreport: %s/good-report.md\ncheck: format analyze\nexpected-min: 20\nstub-write: src/good.txt\n' "$batch" "$batch" > "$repo/$batch/good.md"
waves "bad good"; row bad 8 60
STUB_CONTENT=BROKEN run_jobs
if [ "$rc" = 1 ] && logged "committed good" && ! logged "committed bad" && ! done_has bad &&
  grep -q "check format analyze" "$STUB_TOOLS_LOG" && ! grep -q BROKEN "$repo/src/app.dart"; then r=0; else r=1; fi
report "an over-cap job is checked by the runner before it is accepted; a broken one is parked, its sibling committed" "$r"

# 4. A parked job's files are saved as a patch and leave the tree: its sibling's combined check passes.
fixture parkdiff
printf 'allow: src/parked.txt · %s/pk-report.md\nreport: %s/pk-report.md\nexpected-min: 20\nturns: 5\nstub-write: src/parked.txt\nstub-rc: 1\n' "$batch" "$batch" > "$repo/$batch/pk.md"
brief sib
waves "pk sib"; row pk 8 60
run_jobs
if [ "$rc" = 1 ] && logged "committed sib" && done_has sib && ! done_has pk && [ ! -e "$repo/src/parked.txt" ] &&
  grep -qs "src/parked.txt" "$work/parked-pk.patch" &&
  [ "$(last_line)" = "RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): pk (their logs: $batch/flash-<job>.log)" ]; then r=0; else r=1; fi
report "a parked job's diff is saved to the work folder and removed from the tree, so the sibling's combined check passes" "$r"

# 4b. A parked job's allow: files that a sibling lists too, or that were dirty before the run, stay in the tree.
fixture parkshare
mkdir -p "$repo/src" && printf 'base\n' > "$repo/src/dirty.txt" && git -C "$repo" add -A && git -C "$repo" commit -q -m dirtybase || exit 2
printf 'allow: src/parked.txt · src/shared.txt · src/dirty.txt · %s/pk-report.md\nreport: %s/pk-report.md\nexpected-min: 20\nturns: 5\nstub-wait-for: src/shared.txt\nstub-write: src/parked.txt\nstub-rc: 1\n' "$batch" "$batch" > "$repo/$batch/pk.md"
printf 'allow: src/shared.txt · %s/sib-report.md\nreport: %s/sib-report.md\ncheck: format analyze\nexpected-min: 20\nstub-write: src/shared.txt\n' "$batch" "$batch" > "$repo/$batch/sib.md"
waves "pk sib"; row pk 8 60
printf 'edit\n' > "$repo/src/dirty.txt" # dirty after the briefs commit, as a person's edit would be
run_jobs
if [ "$rc" = 1 ] && logged "committed sib" && done_has sib && ! done_has pk && [ ! -e "$repo/src/parked.txt" ] &&
  git -C "$repo" ls-tree -r --name-only HEAD | grep -qx src/shared.txt && grep -qx edit "$repo/src/dirty.txt" &&
  [ "$(last_line)" = "RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): pk (their logs: $batch/flash-<job>.log)" ]; then r=0; else r=1; fi
report "a parked job keeps a sibling's shared file and its own pre-run dirty file in the tree; only its own new file leaves" "$r"

finish
