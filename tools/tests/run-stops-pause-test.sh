#!/usr/bin/env bash
# Part 2 of 5 of the run-stops tests (part 1 is run-stops-test.sh; the shared setup is run-stops-lib.sh):
#   pause-restart        RUN_PAUSE_AFTER_WAVE=1: a restart runs the next wave, it does not pause again
#   resumed-turns        a job whose usage row covers the last resume only (1 turn, 0 min) gets a WARN line
#   waiter-fresh-start   tools/wait-run.sh ignores the STOPPED line of the run before the last `start at`
#
#   bash tools/tests/run-stops-pause-test.sh
. "$(dirname "$0")/run-stops-lib.sh"

# 5. RUN_PAUSE_AFTER_WAVE=1 (reviews on): the run pauses after wave 1; the restart runs wave 2 and does not pause again.
fixture pause
brief w1j; brief w2j
waves w1j w2j
rc=0; ( cd "$repo" && PATH="$tmp/bin:$PATH" RUN_WORK="$work" RUN_PAUSE_AFTER_WAVE=1 timeout -k 5 60 bash tools/run-jobs.sh "$batch" ) > "$out" 2>&1 || rc=$?
first=$rc
rc=0; ( cd "$repo" && PATH="$tmp/bin:$PATH" RUN_WORK="$work" RUN_PAUSE_AFTER_WAVE=1 timeout -k 5 60 bash tools/run-jobs.sh "$batch" ) > "$out" 2>&1 || rc=$?
if [ "$first" = 1 ] && grep -q "PAUSED after wave 1" "$repo/$batch/run.log" && done_has w1j && done_has w2j &&
  ! grep -q "PAUSED after wave 2" "$repo/$batch/run.log" && logged "committed w2j" && [ "$rc" = 0 ]; then r=0; else r=1; fi
report "a restart after a pause runs the next wave and does not pause again (first exit $first, second $rc)" "$r"

# 5b. A session that resumed (usage row: 1 turn, 2 s) for a job that ran 6+ minutes (seconds here): a WARN line names it.
fixture resumed
brief rj "stub-sleep: 6"
waves rj; row rj 1 2
run_jobs
if [ "$rc" = 0 ] && logged "WARN: rj logged 1 turns, 0 min but ran " && logged "last resume only"; then r=0; else r=1; fi
report "a usage row that covers the last resume only gets a WARN with the job's wall time" "$r"

# 6. wait-run.sh: the STOPPED line before the last `start at` is old; a run that has started and not ended is running (4).
wd="$tmp/wait/docs/briefs/w"; mkdir -p "$wd" "$tmp/wait/state"
# The times are relative to now: fixed dates made the run an OVERRUN once the clock passed expected-min (m165, Nov 25).
stamp() { date -d "$1 minutes ago" "+%Y-%m-%d %H:%M:%S"; }
{
  echo "$(stamp 40) start at aaaaaaa on m16"
  echo "$(stamp 30) STOPPED: PAUSED after wave 1"
  echo "RESULT: STOPPED: PAUSED after wave 1"
  echo "$(stamp 2) start at bbbbbbb on m16"
  echo "$(stamp 2) start job1"
} > "$wd/run.log"
printf 'job: w j\nexpected-min: 600\nreport: x\n' > "$wd/job1.md"
rcw=0; WAIT_STATE_DIR="$tmp/wait/state" bash "$loc/tools/wait-run.sh" "$wd" --max 2 > "$out" 2>&1 || rcw=$?
if [ "$rcw" = 4 ]; then r=0; else r=1; fi
report "wait-run.sh does not take the stop line of the run before the last start at for the current run (exit $rcw, want 4)" "$r"
printf '2026-11-24 22:30:00 STOPPED: PAUSED after wave 1\nRESULT: STOPPED: PAUSED after wave 1\n' >> "$wd/run.log"
rcw=0; WAIT_STATE_DIR="$tmp/wait/state" bash "$loc/tools/wait-run.sh" "$wd" --max 2 > "$out" 2>&1 || rcw=$?
if [ "$rcw" = 1 ]; then r=0; else r=1; fi
report "wait-run.sh reports the stop line the run itself logged (exit $rcw, want 1)" "$r"

# 6b. tune4 T1, the stale waiter: a waiter launched before the restarted runner wrote its `start at` line must not
#     return the stop of the run before (PAUSED). Without --since that old stop is returned at once (exit 1: the bug).
wd2="$tmp/wait2/docs/briefs/w"; mkdir -p "$wd2" "$tmp/wait2/state"
printf '2026-11-24 22:00:00 start at aaaaaaa on m16\n2026-11-24 22:10:00 STOPPED: PAUSED after wave 1\nRESULT: STOPPED: PAUSED after wave 1\n' > "$wd2/run.log"
printf 'job: w j\nexpected-min: 600\nreport: x\n' > "$wd2/job1.md"
rcw=0; WAIT_STATE_DIR="$tmp/wait2/state" bash "$loc/tools/wait-run.sh" "$wd2" --max 2 > "$out" 2>&1 || rcw=$?
old_rc=$rcw
since=$(date +%s)
rcw=0; WAIT_STATE_DIR="$tmp/wait2/state" bash "$loc/tools/wait-run.sh" "$wd2" --max 2 --since "$since" > "$out" 2>&1 || rcw=$?
if [ "$old_rc" = 1 ] && [ "$rcw" = 4 ] && grep -q "waiting for the runner's new start at" "$out"; then r=0; else r=1; fi
report "a waiter with --since does not return the old stop before the restart's start at line (without it exit $old_rc; with it $rcw, want 4)" "$r"
printf '%s start at bbbbbbb on m16\n' "$(date '+%F %T')" >> "$wd2/run.log"
rcw=0; WAIT_STATE_DIR="$tmp/wait2/state" bash "$loc/tools/wait-run.sh" "$wd2" --max 2 --since "$since" > "$out" 2>&1 || rcw=$?
if [ "$rcw" = 4 ] && ! grep -q "PAUSED" "$out"; then r=0; else r=1; fi
report "after the new start at line the --since waiter follows the new run (exit $rcw, want 4, no old stop printed)" "$r"
rcw=0; WAIT_STATE_DIR="$tmp/wait2/state" WAIT_START_GRACE_S=1 bash "$loc/tools/wait-run.sh" "$wd" --max 5 --since "$(( $(date +%s) - 10 ))" > "$out" 2>&1 || rcw=$?
if [ "$rcw" = 5 ]; then r=0; else r=1; fi
report "a --since waiter with no newer start at line gives up with NO START (exit $rcw, want 5)" "$r"

finish
