#!/usr/bin/env bash
# The unattended job runner for flash-worker (low-usage mode). It runs a folder
# of briefs in waves, checks and commits each job, has a second cheap worker
# review each job and then the whole run, and stops only when a person or
# Claude is truly needed. The framework is described in docs/flash-framework.md.
#
#   tools/run-jobs.sh <briefs-dir> [--logs <dir>] [--no-review] [--dry-run]
#   tools/run-jobs.sh <briefs-dir> --drop <job>   (never run <job>; appends to dropped.txt)
#   touch <briefs-dir>/STOP   (stops a running runner between steps; never kill it)
#
# <briefs-dir>/waves.txt: one wave per line, job names (brief files without
# .md) separated by spaces; `#` starts a comment. Jobs of one wave run at the
# same time (at most 3) and must share no files.
#
# For each wave:
#   1. start the jobs (tools/flash.sh --brief); a job listed in <briefs-dir>/done.txt
#      (`<job> <sha>`, written after its commit; older batches without a done.txt: a
#      committed report) or in dropped.txt is skipped, so the runner is safe to start again;
#   2. a job that stopped with result 4 (files outside its allow: list): known
#      generated churn (CHURN_OUTSIDE, from tools/churn.sh: library and m13 PNGs,
#      site/shots, run-base, tv plugin files, stray run-*.patch, a test-written
#      *-results.json) is dropped, one log line per job, so such a job is applied
#      and never a stop; always-fine files (SAFE_OUTSIDE: analysis_options,
#      .gitignore, .gitattributes, pubspec.lock) are applied; any other file stops;
#   3. new test files are run against the old code: one that passes there was
#      not written test-first and STOPS the run, unless the job's brief has a
#      line `tests-first: exempt <reason>` (pure refactors, docs) and the test
#      lies under one of its allow: paths;
#   4. tools/check.sh on the combined tree (a failing suite, but never format or
#      analyze, is tried once more with the packages fetched), then
#      tools/review.sh: any FAIL, or a touched lib file over SIZE_STOP lines, stops the run;
#   5. each job is committed (tools/commit-job.sh; pushed only with RUN_PUSH=1, see below);
#   6. a reviewer job per committed job writes <job>-review-report.md. Reviews run
#      in the background while the next wave works (at most MAX_JOBS, default 3, jobs in all,
#      the review chain counting as one; m17 two lines: main MAX_JOBS=2, side MAX_JOBS=1); their report files are committed at the
#      next serial point (after the next wave commit), staging only those files.
#      A plan with a single wave skips this review: the run review covers it.
# At the end one more worker job reads everything since the run's first commit
# and writes <briefs-dir>/REVIEW.md; it runs in the background under the same 5 s
# check_stop poll as a job, so RUN_MAX_MIN stops a stuck review. Claude reads its
# Summary and writes one fix brief. Progress and stops: <briefs-dir>/run.log (a
# STOPPED line with no later `start at` line needs attention).
# Working files (run-base, run-check.log, run-review.log, run-commit.log, patches, markers) live in
# .dart_tool/run-jobs/<briefs-dir name> (gitignored), never in the briefs dir; RUN_WORK overrides. run-base is
# set once, at the batch's first start (also logged in run.log as `run-base <sha>`, so a fresh clone recovers it).
# Records (run.log, done.txt, reports, STOP.md, REFUSALS.md) are committed only by tools/commit-record.sh, at each
# serial point, at a stop and at the end; a refused one stops the run (RECORD_REFUSED), never retried.
# A job committed by hand after a stop is marked `HAND-FIX <job>: <what>` in run.log (or <briefs-dir>/<job>-handfixed,
# or a `Hand-fixed:` commit line): a restart logs a WARN and runs its tests-first proof and worker review.
# Review jobs drop generated churn too; a result-4 job's patch holds only its allow: and report: paths and the always-fine files.
# Before the first wave a preflight (tools/flash.sh --preflight) must show the worker can run flutter and tools/check.sh
# (PREFLIGHT_SKIP=1 skips it). A failed suite is tried once more; PathNotFoundException retries at once; format and analyze never do.
# Before every wave the base check (tools/run-base.sh: format and analyze of the last commit) must pass (RUN_BASE_CHECK_SKIP=1 skips it).
# Every brief's report: line must be exactly one bare path (no second report: line, no words after it), or the run stops before wave 1.
# STOP file: <briefs-dir>/STOP is checked before each wave, job start, review and commit; present, the runner kills its children
# at once (STOPPED: stop file; removed at the next start). Other stops first wait for a running wave review and commit its report.
# Never revert a job's commits without `--drop <job>` first. Every stop writes <briefs-dir>/STOP.md through tools/run-stop.sh
# and commits it; the next start removes it.
# One runner per batch: the work folder's lock holds its pid (a second one exits 2, `RESULT: refused`); a dead pid's lock is replaced.
# Time limits (tools/run-limits.sh): RUN_MAX_MIN (else the computed backstop) past which `STOPPED: TIMEOUT`; a job's limit is its
# expected-min: x1.5, and a job past it or failed is parked alone (siblings finish, then the run stops naming it). A job over
# RUN_TURN_CAP turns (120; `turns: <n>` raises it) is accepted with a WARN, else parked. Every run ends with
# `RESULT: DONE: <n> jobs, <m> min` or `RESULT: STOPPED: <cause>`.
# Pushes: only with RUN_PUSH=1 and NO_PUSH unset (NO_PUSH=1 wins): the job commits and the extras; records are not pushed.
# FLASH_CMD (default tools/flash.sh) runs the preflight and every job, so a stand-in worker can drive a run.
# WORKER=flash|claude picks the worker (claude: tools/claude-worker.sh; FLASH_CMD wins), logged as `worker: <name>`.
# Helpers: tools/run-steps.sh, run-wave.sh, run-review.sh (and run-gate.sh, the brief gate), sourced after the cd below.
# Exit code: 0 done, 1 stopped, 2 bad use.
set -u
unset CHECK_ANALYZE_PKGS # the runner always analyzes the whole workspace (flash.sh scopes the workers' own analyze)
dir=$(cd "$(dirname "$0")" && pwd) || exit 2
cd "$dir/.." || exit 2
. "$dir/churn.sh" || exit 2
. "$dir/run-steps.sh" || exit 2
. "$dir/run-review.sh" || exit 2
. "$dir/run-wave.sh" || exit 2
# The per-step limits and the backstop. A folder holding only the runner's files, as the fixture
# copies in tools/tests do, has no run-limits.sh: no limit of its own, as before they existed.
[ -f "$dir/run-limits.sh" ] && . "$dir/run-limits.sh"
[ -f "$dir/run-base.sh" ] && . "$dir/run-base.sh" # the base check; an older fixture has no such file
[ -f "$dir/run-gate.sh" ] && . "$dir/run-gate.sh" # the brief gate (p4g's); an older fixture has no such file
# tune4: tree kill (K2), hung-job guard and phase lines (T2, M2); an older fixture has neither file
[ -f "$dir/proc-lib.sh" ] && . "$dir/proc-lib.sh"
[ -f "$dir/run-guard.sh" ] && . "$dir/run-guard.sh"
type phase > /dev/null 2>&1 || phase() { :; } # an older fixture has no run-guard.sh
# Files outside a job's allow: list that are applied and committed (always fine).
SAFE_OUTSIDE='^(([^/]+/)*analysis_options\.yaml|\.gitignore|\.gitattributes|([^/]+/)*pubspec\.lock)$'
# Known generated churn outside the list: dropped (never copied), logged per job. The one
# list is tools/churn.sh's, sourced above: CHURN_REGEX and CHURN_PATHS (the unchurn below).
CHURN_OUTSIDE=$CHURN_REGEX
unchurn() { churn_revert > /dev/null; } # only what was clean at the wave's start (churn_snapshot below)
SIZE_STOP=380
RUN_TURN_CAP=${RUN_TURN_CAP:-120} # the most turns one job may take; a brief line `turns: <n>` raises it for that job
# A brief's report: line must be exactly one bare path (spaces, quotes and backticks are refused).
REPORT_BARE='^[^[:space:]`"'\'']+$'

B="" LOGS="" review=1 dry=0 drop=""
while [ $# -gt 0 ]; do
  case "$1" in
    --logs) LOGS=${2:?}; shift 2 ;;
    --no-review) review=0; shift ;;
    --dry-run) dry=1; shift ;;
    --drop) drop=${2:?}; shift 2 ;;
    -h|--help) sed -n '2,68p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "Unknown option: $1 (try --help)" >&2; exit 2 ;;
    *) B=${1%/}; shift ;;
  esac
done
if [ -n "$drop" ] && [ -n "$B" ] && [ -d "$B" ]; then
  echo "$drop" >> "$B/dropped.txt"; echo "dropped $drop: $B/dropped.txt (commit it)"; exit 0
fi
[ -n "$B" ] && [ -f "$B/waves.txt" ] || { echo "Usage: tools/run-jobs.sh <briefs-dir> (it needs <briefs-dir>/waves.txt)" >&2; exit 2; }
# The worker (header: WORKER), resolved before the first FLASH_CMD use; an explicit FLASH_CMD wins.
WORKER=${WORKER:-flash}
case $WORKER in
  flash) ;;
  claude) [ -n "${FLASH_CMD:-}" ] || FLASH_CMD=tools/claude-worker.sh ;;
  *) echo "WORKER must be flash or claude, got $WORKER" >&2; exit 2 ;;
esac
LOGS=${LOGS:-$B}
WORK=${RUN_WORK:-.dart_tool/run-jobs/${B//\//_}}
mkdir -p "$WORK"
RUN_MAX_MIN=${RUN_MAX_MIN:-} # empty: the computed backstop, set at the start below
case $RUN_MAX_MIN in *[!0-9]*) echo "RUN_MAX_MIN takes whole minutes; using the backstop" >&2; RUN_MAX_MIN="" ;; esac
RUN_START_S=$(date +%s) # the run's time limit counts from here (time_check)
mapfile -t WAVES < <(sed 's/#.*//' "$B/waves.txt" | awk 'NF')

note() { echo "$(date '+%F %T') $*" | { if [ -f tools/log-mask.sh ]; then bash tools/log-mask.sh; else cat; fi; } | tee -a "$B/run.log"; }
result() { echo "RESULT: $*" | { if [ -f tools/log-mask.sh ]; then bash tools/log-mask.sh; else cat; fi; } | tee -a "$B/run.log"; } # the last line of every run, printed and in run.log
kill_tree() { local c; for c in $(ps -ef 2>/dev/null | awk -v p="$1" '$3==p{print $2}'); do kill_tree "$c"; done; kill "$1" 2>/dev/null; }
type tree_kill > /dev/null 2>&1 && kill_tree() { tree_kill "$1"; } # tools/proc-lib.sh: also the Windows twins (K2)
check_stop() { # the time limit first, then the STOP file: either one stops the run
  time_check
  [ -f "$B/STOP" ] || return 0
  stop "stop file"
}
handfixed() { # handfixed <job>: was its commit made by hand after a stop?
  [ -f "$B/$1-handfixed" ] && return 0
  # only the job named right after "HAND-FIX " counts, never a free-text mention of it
  grep -qE "(^|[^A-Za-z0-9_-])HAND-FIX $1:" "$B/run.log" 2>/dev/null && return 0
  git log -1 --format=%B -- "$B/$1-report.md" | grep -qi '^Hand-fixed:'
}
is_done() { # is_done <job>: in done.txt; no done.txt (older batch): report committed at HEAD
  if [ -f "$B/done.txt" ]; then
    grep -q "^$1 " "$B/done.txt" && return 0
    handfixed "$1" && committed "$B/$1-report.md"; return
  fi
  committed "$B/$1-report.md"
}
is_dropped() { grep -qxF "$1" "$B/dropped.txt" 2>/dev/null; }
stop() { # stop <cause> [flash-log]: STOP.md first, then the children; the STOP file kills at once
  local cause=$1 log=${2:-} p
  note "STOPPED: $cause"
  write_stop "$cause" "$log"
  # A wave review running in the background holds another job's work: let it finish and flush
  # its report before the kill, or that report is lost. The STOP file is the one cause that
  # kills at once, because a person asking for the run to end wants it gone now.
  case $cause in "stop file") ;; *) flush_reviews wait ;; esac
  for p in $(jobs -p); do kill_tree "$p"; done
  wait 2>/dev/null; flush_reviews
  result "STOPPED: $cause"
  save_stop "runner: log and STOP.md at a stop"
  exit 1
}
finding() { echo "- $*" >> "$B/run-findings.md"; note "finding: $*"; }
usage() { # usage <brief path>: the job's turns and minutes, from the flash usage log
  awk -F'	' -v b="$1" 'index($10, b){t=$3; m=$4/60} END{if(t) printf "%d turns, %.0f min", t, m}' "${FLASH_USAGE_LOG:-$HOME/.thumbparty/flash-usage.tsv}" 2>/dev/null
}
committed() { git cat-file -e "HEAD:$1" 2>/dev/null; }
save() { # save <message> <path>...: a record commit through tools/commit-record.sh only (it fixes the message)
  local p keep=() # a refusal stops the run; stop() saves its log through here, so a refused run returns at once
  [ -n "${RECORD_REFUSED:-}" ] && return 1
  shift
  [ -f "$B/REFUSALS.md" ] && set -- "$@" "$B/REFUSALS.md" # the refusals table is committed with run.log
  for p in "$@"; do [ -n "$(git status --porcelain --ignored -- "$p")" ] && keep+=("$p"); done
  [ ${#keep[@]} -gt 0 ] || return 0
  [ -x tools/commit-record.sh ] && tools/commit-record.sh "${keep[@]}" >> "$WORK/run-commit.log" 2>&1 && return 0
  RECORD_REFUSED=1
  stop "record commit refused (see run-commit.log): tools/commit-record.sh"
}
save_extras() { # save_extras <message> <path>...: the runner's own commit of always-fine files a job left outside its list
  local msg=$1 p
  shift
  for p in "$@"; do [[ $p =~ $SAFE_OUTSIDE ]] || stop "save_extras refused $p: not an always-fine file (SAFE_OUTSIDE)"; done
  git add -- "$@"
  git diff --cached --quiet -- "$@" && return 0
  git commit -q -m "$msg" -- "$@" && { pushing || return 0; git push -q origin "HEAD:refs/heads/$(git rev-parse --abbrev-ref HEAD)"; }
}
pushing() { [ -n "${RUN_PUSH:-}" ] && [ -z "${NO_PUSH:-}" ]; } # the one push switch: RUN_PUSH=1, NO_PUSH wins
report_bad() { # report_bad <job>: why the brief's report: line is not one bare path (nothing when it is)
  local n v
  n=$(grep -c '^report:' "$B/$1.md")
  [ "$n" -eq 0 ] && { echo "no report: line"; return; }
  [ "$n" -gt 1 ] && { echo "two report: lines"; return; }
  v=$(sed -n 's/^report: *//p' "$B/$1.md" | tr -d '\r')
  [[ $v =~ $REPORT_BARE ]] || echo "${v:-nothing after report:}"
}
brief_lint() { # brief_lint: every job still to run has exactly one bare report: path; a dry run prints LINT FAIL lines
  local wave j why bad=0
  for wave in "${WAVES[@]}"; do
    for j in $wave; do
      if is_dropped "$j" || is_done "$j"; then continue; fi
      [ -f "$B/$j.md" ] || continue # the wave loop's own message covers a missing brief
      why=$(report_bad "$j"); [ -n "$why" ] || continue
      bad=1
      if [ $dry -eq 1 ]; then echo "LINT FAIL $j: report: line must be exactly one bare path (got: $why)"
      else note "STOPPED: brief lint: $j: report: line must be exactly one bare path (got: $why)"; fi
    done
  done
  return $bad
}
# The brief gate (tools/run-gate.sh, p4g's): a dry run and the start ask it, when present, and a
# refusal is the stop. A folder without run-gate.sh (an older fixture) skips it, as before.
gate_step() { # gate_step <dry|start>: a refusal's own message is printed (dry, exit 1) or the stop's cause
  type brief_gate > /dev/null 2>&1 || return 0
  local msg
  if msg=$(brief_gate "$1" 2>&1); then return 0; fi
  [ "$1" = dry ] && { echo "${msg:-the brief gate refused this plan}"; exit 1; }
  stop "brief gate: ${msg:-refused (see $B/run.log)}"
}

if [ $dry -eq 1 ]; then
  n=0
  for wave in "${WAVES[@]}"; do
    n=$((n + 1)); echo "wave $n:"
    for j in $wave; do
      [ -f "$B/$j.md" ] || { echo "  $j: MISSING $B/$j.md"; continue; }
      if is_dropped "$j"; then echo "  $j: skip (dropped)"; elif is_done "$j"; then echo "  $j: skip (committed)"; else echo "  $j: run"; fi
    done
  done
  brief_lint
  gate_step dry
  echo "then: the run's review -> $B/REVIEW.md"; exit 0
fi

# The review state that the helpers in tools/run-review.sh write and read.
RV_NAMES=()   # the jobs (and their commit ranges) the next wave review covers
RV_RANGES=()
PENDING=()    # jobs whose review was started and whose report is not committed yet
REVPIDS=()    # the background review chains' pids
DROPPED="" APPLIED="" # set by apply_safe (tools/run-steps.sh): churn dropped, always-fine files applied


# The run's own limit: an explicit RUN_MAX_MIN wins, else the computed backstop of the jobs still
# to do. A folder without run-limits.sh keeps the fixed 360, and no job left keeps one job's time.
if [ -z "$RUN_MAX_MIN" ] && declare -F run_backstop_min > /dev/null; then
  RUN_MAX_MIN=$(run_backstop_min "$B/waves.txt")
  [ "$RUN_MAX_MIN" -ge "$RUN_EXPECT_DEFAULT_MIN" ] || RUN_MAX_MIN=$RUN_EXPECT_DEFAULT_MIN
  note "RUN_MAX_MIN=$RUN_MAX_MIN min (computed backstop of the jobs still to do)"
fi
[ -n "$RUN_MAX_MIN" ] || RUN_MAX_MIN=360

lock_take # after the dry run, which changes nothing: a second runner on this batch exits 2 here
branch=$(git rev-parse --abbrev-ref HEAD)
note "start at $(git rev-parse --short HEAD) on $branch"
note "worker: $WORKER" # the line tools/job-metrics.sh reads for a batch's worker
declare -F refusals_start > /dev/null && refusals_start # tools/run-refusals.sh: the guard's start note, no earlier stops
[ -f tools/proc-sweep.sh ] && [ -z "${PROC_SWEEP_SKIP:-}" ] && { bash tools/proc-sweep.sh < /dev/null 2>&1 | bash tools/proc-mask.sh | while IFS= read -r l; do note "proc-sweep: $l"; done; } # tune4 K3: report only
[ -f "$B/STOP" ] && { rm -f "$B/STOP"; note "removed the old stop file"; }
clear_last_stop
if [ ! -s "$WORK/run-base" ]; then # once, at the batch's first start; recovered from run.log on a fresh clone
  sed -n 's/.* run-base \([0-9a-f]\{7,40\}\)$//p' "$B/run.log" 2>/dev/null | head -n 1 > "$WORK/run-base"
  [ -s "$WORK/run-base" ] || { [ -s "$B/run-base" ] && cp "$B/run-base" "$WORK/run-base" || git rev-parse HEAD > "$WORK/run-base"; }
  note "run-base $(cat "$WORK/run-base")"
fi
[ -f .dart_tool/package_config.json ] || { note "fetching packages (new folder)"; flutter pub get > "$WORK/run-pub.log" 2>&1; }
for r in "$B"/*-review-report.md; do # reports of an earlier run that stopped before it could commit them
  [ -f "$r" ] && ! committed "$r" && { save "review report left by an earlier run: $(basename "$r")" "$r"; note "committed the left-over $(basename "$r")"; }
done

# Brief lint: the runner commits the report: path whole, so it must be exactly one bare path.
brief_lint || lint_stop
gate_step start

# Preflight: a worker that cannot run flutter and tools/check.sh would run blind (bugs10 job 1),
# so one tiny real worker call proves it before any job starts. PREFLIGHT_SKIP=1 skips it.
if [ -z "${PREFLIGHT_SKIP:-}" ]; then
  phase preflight
  if ${FLASH_CMD:-tools/flash.sh} --preflight > "$WORK/run-preflight.log" 2>&1 < /dev/null; then note "preflight ok: the worker ran flutter --version and tools/check.sh --list"
  else stop "preflight failed: the worker cannot run flutter or tools/check.sh in its sandbox, so no job would run tests (see $WORK/run-preflight.log); nothing was started"; fi
  declare -F refusals_scan > /dev/null && { refusals_scan preflight "$WORK/run-preflight.log" preflight || true; } # a row: `no log`
fi

wn=0
for wave in "${WAVES[@]}"; do
  wn=$((wn + 1))
  check_stop
  if [ -n "${RUN_BASE_CHECK_SKIP:-}" ]; then note "base check skipped (RUN_BASE_CHECK_SKIP)"
  elif declare -F run_base_check > /dev/null; then
    run_base_check "$WORK/run-base-check.log" ||
      stop "the base $RUN_BASE_WHY (log $WORK/run-base-check.log); no job of wave $wn was started" \
        "$WORK/run-base-check.log"
  fi
  [ "$(wc -w <<< "$wave")" -le 3 ] || stop "a wave has more than 3 jobs: $wave"
  phase worker
  started=() pids=() since=() resumed=(); churn_snapshot "$WORK/churn-snapshot" # unchurn reverts only what is clean now
  for j in $wave; do
    check_stop
    is_dropped "$j" && { note "skip $j (dropped)"; continue; }
    is_kept "$j" && { note "skip $j (kept: apply: no arm already ran)"; continue; }
    [ -f "$B/$j.md" ] || stop "no brief $B/$j.md"
    committed "$B/$j.md" || stop "the brief $B/$j.md is not committed (job folders are cut from the last commit)"
    if is_done "$j"; then
      if committed "$B/$j-report.md" && handfixed "$j"; then handfix_recheck "$j"; fi
      note "skip $j (already done)"; continue
    fi
    if [ -f "$B/$j-report.md" ]; then note "resume $j (applied by hand, not committed yet)"; resumed+=("$j"); continue; fi
    slot_wait
    [ ${#started[@]} -gt 0 ] && { sleep 25; check_stop; }
    note "start $j"
    since+=("$(date +%s)") # the job's limit counts from here
    ${FLASH_CMD:-tools/flash.sh} --brief "$B/$j.md" > "$LOGS/flash-$j.log" 2>&1 < /dev/null &
    pids+=($!) started+=("$j")
  done
  if [ ${#started[@]} -eq 0 ] && [ ${#resumed[@]} -eq 0 ]; then
    # nothing ran; a hand-fixed job rechecked above still gets its worker review (one for the wave)
    wave_review "$wn"
    if [ -n "$WREV" ]; then
      save "runner: log and review brief for hand-fixed jobs of wave $wn" "$B/run.log" "$B/done.txt" "$B/$WREV-review.md"
      check_stop; start_reviews "$WREV"
    fi
    continue
  fi
  ok=("${resumed[@]}") parked=() extra=()
  limits=() # each started job's own limit in seconds; 0 (no run-limits.sh): STOP file only
  for i in "${!started[@]}"; do
    limits[$i]=0
    declare -F run_job_limit_s > /dev/null && limits[$i]=$(run_job_limit_s "$B/${started[$i]}.md")
  done
  wave_wait # one poll: every job's limit, the STOP file, then the exits (tools/run-wave.sh)
  if [ ${#ok[@]} -gt 0 ]; then
    unchurn
    dart_fix "${ok[@]}"
    phase tests-first; tests_first "${ok[@]}"; leftovers "${ok[@]}"
    phase check; checks "${ok[*]}"
    for j in "${ok[@]}"; do ci_patch "$j"; done
    phase apply
    reviewed=()
    wave_from=$(git rev-parse HEAD)
    for j in "${ok[@]}"; do
      head -n 40 "$B/$j-report.md" | grep -q '^## Summary' || finding "$j's report has no Summary block in its first 40 lines"
      check_stop
      tools/commit-job.sh "$B/$j.md" $(pushing && echo --push) >> "$WORK/run-commit.log" 2>&1 || stop "commit of $j refused (see $WORK/run-commit.log)"
      note "committed $j: $(git log --oneline -1)"
      echo "$j $(git rev-parse HEAD)" >> "$B/done.txt"
    done
    # one worker review per wave, over all the jobs committed in it (and any hand-fixed job rechecked in it)
    RV_NAMES+=("${ok[@]}"); RV_RANGES+=("$wave_from..$(git rev-parse HEAD)")
    phase review; wave_review "$wn"; [ -n "$WREV" ] && reviewed+=("$WREV")
    [ ${#extra[@]} -gt 0 ] && save_extras "files outside the jobs' lists, applied by the runner (always-fine list): ${ok[*]}" "${extra[@]}"
    paths=("$B/run.log" "$B/done.txt"); [ -f "$B/run-findings.md" ] && paths+=("$B/run-findings.md")
    for j in "${reviewed[@]}"; do paths+=("$B/$j-review.md"); done
    save "runner: log and review briefs after ${ok[*]}" "${paths[@]}"
    flush_reviews
    check_stop; [ ${#reviewed[@]} -gt 0 ] && start_reviews "${reviewed[@]}"
  fi
  if [ ${#parked[@]} -gt 0 ]; then # the first parked job's log goes into STOP.md, quoted by its outside block
    stop "jobs that failed or passed their limit (parked, not committed): ${parked[*]} (their logs: $LOGS/flash-<job>.log)$(declare -F refusal_suffix > /dev/null && refusal_suffix)" \
      "$LOGS/flash-${parked[0]}.log"
  fi
  pause_after_wave "$wn"
done

flush_reviews wait
check_stop
[ $review -eq 1 ] && ! committed "$B/REVIEW.md" && final_review
declare -F refusals_end > /dev/null && refusals_end # a review's refused command: STOPPED, after everything is committed
# METRICS line per worker log (tools/job-metrics.sh); only before DONE; a failure changes nothing.
if [ -f tools/job-metrics.sh ]; then
  bash tools/job-metrics.sh "$B" --append > "$WORK/run-metrics.log" 2>&1 ||
    note "WARN: tools/job-metrics.sh failed (see $WORK/run-metrics.log); the run's result is unchanged"
fi
note "DONE: every job is committed. Claude reads the Summary of $B/REVIEW.md, verifies its findings and writes one fix brief"
result "DONE: $(printf '%s\n' "${WAVES[@]}" | wc -w) jobs, $(( ($(date +%s) - RUN_START_S) / 60 )) min"
paths=("$B/run.log"); [ -f "$B/run-findings.md" ] && paths+=("$B/run-findings.md")
save "runner: log at the end of the run" "${paths[@]}"
