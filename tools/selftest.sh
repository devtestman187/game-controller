#!/usr/bin/env bash
# Runs the shell tooling's own tests: every <dir>/*-test.sh.
#
#   tools/selftest.sh              # runs tools/tests/*-test.sh
#   tools/selftest.sh <dir>        # runs <dir>/*-test.sh
#   tools/selftest.sh -j <n>       # up to n scripts at once: n a whole number 1-16 (default 1)
#   tools/selftest.sh -h           # this help
#
# Each script runs under timeout(1) so a hung test can't stall the check.
# -j <n> (or SELFTEST_JOBS=<n>; the option wins) runs up to n scripts at once. The
# output keeps the list order: a script's line prints once every script before it
# has finished, so the lines and the RESULT line match a run with -j 1.
# SELFTEST_TIMEOUT: seconds allowed per script (default 120).
# SELFTEST_TIMEOUTS: per-script limits as basename=seconds pairs, comma separated
# (default run-wire-test.sh=240,run-wire2-test.sh=240: their runner cases are the slow ones;
# check-cache-keys-test.sh=240,check-cache-par-test.sh=240: near the 120 s cap under a full check's load (check-load, Dec 9);
# affected-test.sh=240: 48 s alone but 118-120 s under a full check, 2 timeouts in 6 checks (Dec 14);
# selftest-remember-test.sh=240: about 60 s alone).
# A script not named there gets SELFTEST_TIMEOUT.
# SELFTEST_ONLY: comma-separated test file names (e.g. a-test.sh,b-test.sh); when set, only those scripts
# run. The runner's combined check sets it for the wave's changed tools/ files; a direct check runs them all.
# SELFTEST_SKIP: comma-separated test file names to leave out (the mirror of SELFTEST_ONLY).
# SELFTEST_SUITE: runner = only the scripts named in <dir>/runner-suite.txt; rest = every script not named there.
# Unset runs all. Any other value is bad input, as is a list entry with no script (a stale list), or runner with
# no list file. It combines with SELFTEST_ONLY and SELFTEST_SKIP: a script must pass every filter.
# SELFTEST_LOCK: lock file, from the repository root (default .dart_tool/selftest.lock, shared by every
# suite, so the runner and rest suites never run at the same time). A second copy on the same lock is refused
# (exit 3); a stale lock (its pid no longer alive) is replaced.
# SELFTEST_LOCK_WAIT: seconds a second copy waits (polling every second) for a live lock before it refuses
# as above. Unset or 0 refuses at once. tools/check.sh sets it so its two suites run one after the other.
# SELFTEST_PASSES: the file of remembered passes, set by a cached check.sh (tools/selftest-remember.sh): a tools/tests
# script that passed and whose inputs have not changed is not run again. Unset (--no-cache, a direct run), all run.
#
# Output: one PASS|FAIL|TIMEOUT <script> (<n>s) line per script, the failing
# script's FAIL lines and the place of its log (kept; a passing script's is not)
# indented under it, and a RESULT line last.
# Exit codes: 0 all passed · 1 any failed · 2 any timed out · 3 bad arguments
# or setup (missing folder, no *-test.sh, another copy running).
# Works in Git Bash on Windows and bash on macOS/Linux.
set -u
# The tests must not see the runner's own settings (WORKER, NO_PUSH, CHECK_*, FLASH_WORKER): a combined check run by
# tools/run-jobs.sh passes them down, and they changed the run-wire test (rehearsal1, process6).
unset WORKER NO_PUSH RUN_PUSH CHECK_FAIL_FAST CHECK_SKIP RUN_CHECK_SKIP FLASH_WORKER

cd "$(dirname "$0")/.." || exit 2

# A plain one-line refusal, ending on the RESULT line the script rules ask for.
bad_input() {
  echo "RESULT: BAD INPUT: $1"
  exit 3
}

dir="tools/tests"
folder=""
folder_given=""
jobs_arg=""
jobs_given=""
nargs=$#
all_args="$*"
while [ $# -gt 0 ]; do
  case "$1" in
    -h | --help)
      sed -n '2,38p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -j)
      [ $# -ge 2 ] || bad_input "-j needs the number of scripts to run at once (1-16)"
      jobs_arg="$2"
      jobs_given=1
      shift
      ;;
    -*) bad_input "unknown option: $1 (try --help)" ;;
    *)
      [ -z "$folder_given" ] || bad_input "one folder at most (got $nargs: $all_args)"
      folder="$1"
      folder_given=1
      ;;
  esac
  shift
done
[ -z "$folder_given" ] || dir="$folder"

jobs="${SELFTEST_JOBS:-1}"
[ -z "$jobs_given" ] || jobs="$jobs_arg"
case "$jobs" in
  '' | *[!0-9]* | ????*) bad_input "scripts at once (-j or SELFTEST_JOBS) must be a whole number 1-16, got '$jobs'" ;;
esac
jobs=$((10#$jobs))
[ "$jobs" -ge 1 ] && [ "$jobs" -le 16 ] || bad_input "scripts at once (-j or SELFTEST_JOBS) must be 1-16, got '$jobs'"

timeout_s="${SELFTEST_TIMEOUT:-120}"
case "$timeout_s" in
  '' | *[!0-9]*) bad_input "SELFTEST_TIMEOUT must be whole seconds, got '$timeout_s'" ;;
esac
[ "$timeout_s" -gt 0 ] || bad_input "SELFTEST_TIMEOUT must be at least 1 second"

# The per-script limits: basename=seconds pairs, comma separated. A script the
# list doesn't name runs under SELFTEST_TIMEOUT.
timeouts="${SELFTEST_TIMEOUTS:-run-wire-test.sh=240,run-wire2-test.sh=240,check-cache-keys-test.sh=240,check-cache-par-test.sh=240,affected-test.sh=240,selftest-remember-test.sh=240}"
IFS=',' read -ra limits <<< "$timeouts"
for entry in "${limits[@]}"; do
  case "$entry" in
    *=*) ;;
    *) bad_input "SELFTEST_TIMEOUTS entries are name=seconds, got '$entry'" ;;
  esac
  entry_name="${entry%%=*}"
  entry_s="${entry#*=}"
  [ -n "$entry_name" ] || bad_input "SELFTEST_TIMEOUTS entry '$entry' names no script"
  case "$entry_s" in
    '' | *[!0-9]*) bad_input "SELFTEST_TIMEOUTS: $entry_name must be whole seconds, got '$entry_s'" ;;
  esac
  [ "$entry_s" -gt 0 ] || bad_input "SELFTEST_TIMEOUTS: $entry_name must be at least 1 second"
done

# limit_for <script's basename>: its SELFTEST_TIMEOUTS limit, or SELFTEST_TIMEOUT.
limit_for() {
  for entry in "${limits[@]}"; do
    if [ "${entry%%=*}" = "$1" ]; then
      echo "${entry#*=}"
      return 0
    fi
  done
  echo "$timeout_s"
}

command -v timeout > /dev/null 2>&1 || bad_input "timeout isn't on the PATH (it comes with coreutils)"

[ -d "$dir" ] || bad_input "no such folder: $dir"
scripts=()
only="${SELFTEST_ONLY:-}" # a comma list of file names: the scripts not named there are left out
skip="${SELFTEST_SKIP:-}" # a comma list of file names: the scripts named there are left out
suite="${SELFTEST_SUITE:-}"
# The filters and the lock wait are this run's own: unset them so the test scripts (and any selftest.sh they start)
# don't inherit them. SELFTEST_LOCK_WAIT is read at the lock below, before it is unset after that read.
unset SELFTEST_ONLY SELFTEST_SKIP SELFTEST_SUITE
passes="${SELFTEST_PASSES:-}" # the file of remembered passes (check-cache.sh); unset, every script runs
unset SELFTEST_PASSES
suite_names=","
case "$suite" in
  '' | rest) ;;
  runner) ;;
  *) bad_input "SELFTEST_SUITE must be runner or rest, got '$suite'" ;;
esac
suite_list="$dir/runner-suite.txt"
if [ -n "$suite" ] && [ -f "$suite_list" ]; then
  while IFS= read -r name || [ -n "$name" ]; do
    name="${name%$'\r'}"
    [ -n "$name" ] || continue
    [ -f "$dir/$name" ] || bad_input "$suite_list names $name, which is not in $dir"
    suite_names="$suite_names$name,"
  done < "$suite_list"
elif [ "$suite" = runner ]; then
  bad_input "SELFTEST_SUITE=runner needs $suite_list"
fi
for f in "$dir"/*-test.sh; do
  [ -f "$f" ] || continue
  if [ -n "$only" ]; then
    case ",$only," in
      *",${f##*/},"*) ;;
      *) continue ;;
    esac
  fi
  if [ -n "$skip" ]; then
    case ",$skip," in
      *",${f##*/},"*) continue ;;
    esac
  fi
  if [ "$suite" = runner ]; then
    case "$suite_names" in
      *",${f##*/},"*) ;;
      *) continue ;;
    esac
  elif [ "$suite" = rest ]; then
    case "$suite_names" in
      *",${f##*/},"*) continue ;;
    esac
  fi
  scripts+=("$f")
done
[ ${#scripts[@]} -gt 0 ] || bad_input "no *-test.sh scripts in $dir"

# One lock for every suite: two copies on the same lock file can't run at once. With SELFTEST_LOCK_WAIT=<seconds>
# a second copy polls once a second for that long before it refuses.
lock="${SELFTEST_LOCK:-.dart_tool/selftest.lock}"
lock_wait="${SELFTEST_LOCK_WAIT:-0}"
unset SELFTEST_LOCK_WAIT # read above; the scripts started below must not inherit it
case "$lock_wait" in
  '' | *[!0-9]*) bad_input "SELFTEST_LOCK_WAIT must be a whole number of seconds" ;;
esac
mkdir -p "$(dirname "$lock")" || bad_input "can't create the folder for the lock: $(dirname "$lock")"
waited=0
while [ -f "$lock" ]; do
  holder="$(cat "$lock" 2> /dev/null)"
  case "$holder" in
    '' | *[!0-9]*) break ;; # no usable pid recorded: stale, replace it below
    *)
      kill -0 "$holder" 2> /dev/null || break # holder is dead: stale
      [ "$waited" -lt "$lock_wait" ] || bad_input "another selftest.sh is running (pid $holder, lock $lock)"
      sleep 1
      waited=$((waited + 1))
      ;;
  esac
done
printf '%s\n' "$$" > "$lock" || bad_input "can't write the lock: $lock"

tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/thumbparty-selftest-XXXXXX")" || {
  rm -f "$lock"
  bad_input "can't create a temp folder"
}
child=""
failed_logs="/" # the file names of the logs to keep, each between slashes
# The parallel run's scripts: par_pid[k] is script k's timeout process while it runs
# (unset once reaped), par_rc[k] and par_secs[k] are set when it ends.
par_pid=()
par_began=()
par_rc=()
par_secs=()
par_done=0
cleanup() {
  if [ -n "$child" ]; then
    kill "$child" 2> /dev/null
    wait "$child" 2> /dev/null # reap it before removing its log (Windows keeps the file open)
  fi
  for p in "${par_pid[@]+"${par_pid[@]}"}"; do
    kill "$p" 2> /dev/null
    wait "$p" 2> /dev/null
  done
  # A failed script's log stays, in its folder, for whoever looks into it.
  for log in "$tmp"/*; do
    case "$failed_logs" in
      *"/${log##*/}/"*) ;;
      *) rm -rf "$log" ;;
    esac
  done
  rmdir "$tmp" 2> /dev/null
  if [ "$(cat "$lock" 2> /dev/null)" = "$$" ]; then
    rm -f "$lock"
  fi
}
trap cleanup EXIT
trap 'trap "" INT TERM; exit 130' INT
trap 'trap "" INT TERM; exit 143' TERM

# remembered[k]: how long ago scripts[k] passed with the same inputs; such a script is not run.
remembered=()
record_pass() { :; }
if [ -n "$passes" ] && [ "$dir" = tools/tests ] && [ "${BASH_VERSINFO[0]}" -ge 4 ] && [ -f tools/selftest-remember.sh ]; then
  . tools/selftest-remember.sh
fi

# start_script <k>: runs scripts[k] in the background under its limit (a remembered one is done at once).
start_script() {
  local base
  if [ -n "${remembered[$1]:-}" ]; then
    par_rc[$1]=0
    par_secs[$1]=0
    par_done=$((par_done + 1))
    return 0
  fi
  base="$(basename "${scripts[$1]}")"
  timeout "$(limit_for "$base")" bash "${scripts[$1]}" > "$tmp/$base.log" 2>&1 &
  par_pid[$1]=$!
  par_began[$1]=$(date +%s)
}

# reap_finished <started>: records each started script that has ended since the last call; fresh lists those that
# passed.
reap_finished() {
  local k
  fresh=()
  for ((k = 0; k < $1; k++)); do
    [ -n "${par_pid[k]+x}" ] || continue
    kill -0 "${par_pid[k]}" 2> /dev/null && continue
    wait "${par_pid[k]}"
    par_rc[k]=$?
    par_secs[k]=$(($(date +%s) - par_began[k]))
    unset "par_pid[$k]"
    par_done=$((par_done + 1))
    [ "${par_rc[k]}" != 0 ] || fresh+=("$k")
  done
}

# show_result <k> <rc> <secs>: prints scripts[k]'s line (and its FAIL lines), counts it.
show_result() {
  local script="${scripts[$1]}" rc="$2" secs="$3" base
  base="$(basename "$script")"
  if [ -n "${remembered[$1]:-}" ]; then
    printf 'PASS  %s (passed %s)\n' "$script" "${remembered[$1]}"
    passed=$((passed + 1))
    kept=$((kept + 1))
  elif [ "$rc" = 0 ]; then
    printf 'PASS  %s (%ss)\n' "$script" "$secs"
    passed=$((passed + 1))
  elif [ "$rc" = 124 ]; then
    printf 'TIMEOUT %s (%ss)\n' "$script" "$secs"
    echo "TIMEOUT: $script exceeded $(limit_for "$base")s"
    timed_out=$((timed_out + 1))
    keep_log TIMEOUT "$base"
  else
    printf 'FAIL  %s (%ss)\n' "$script" "$secs"
    failed=$((failed + 1))
    if grep -q '^FAIL' "$tmp/$base.log"; then
      grep '^FAIL' "$tmp/$base.log" | sed 's/^/  /'
    else
      echo "  (exit $rc, no FAIL line)"
    fi
    keep_log FAIL "$base"
  fi
}

# keep_log <FAIL|TIMEOUT> <script's basename>: says where its log is, and keeps it. Like check.sh it names no path; the
# first word makes check.sh show the line.
keep_log() {
  failed_logs="$failed_logs$2.log/"
  echo "  $1 log: $2.log in the newest thumbparty-selftest-* folder under the system temp dir"
}

# run_parallel: keeps up to $jobs scripts running, and prints each script's result
# once every script before it has finished, so the output is in list order.
run_parallel() {
  local count=${#scripts[@]} started=0 printed=0 k
  while [ "$printed" -lt "$count" ]; do
    while [ $((started - par_done)) -lt "$jobs" ] && [ "$started" -lt "$count" ]; do
      start_script "$started"
      started=$((started + 1))
    done
    reap_finished "$started"
    # Recorded as each finishes, so a run that is killed keeps the passes it earned.
    for k in ${fresh[@]+"${fresh[@]}"}; do record_pass "$k"; done
    while [ "$printed" -lt "$count" ] && [ -n "${par_rc[printed]+x}" ]; do
      show_result "$printed" "${par_rc[printed]}" "${par_secs[printed]}"
      printed=$((printed + 1))
    done
    sleep 0.1
  done
}

start_all=$(date +%s)
passed=0
failed=0
timed_out=0
kept=0 # passes remembered, not run
if [ "$jobs" -gt 1 ]; then
  run_parallel
else
  # The child runs in the background so the traps above run at once, not after
  # a hung script finishes.
  for k in "${!scripts[@]}"; do
    if [ -n "${remembered[k]:-}" ]; then
      show_result "$k" 0 0
      continue
    fi
    script="${scripts[$k]}"
    log="$tmp/$(basename "$script").log"
    script_limit="$(limit_for "$(basename "$script")")"
    start=$(date +%s)
    timeout "$script_limit" bash "$script" > "$log" 2>&1 &
    child=$!
    wait "$child"
    rc=$?
    child=""
    secs=$(($(date +%s) - start))
    [ "$rc" != 0 ] || record_pass "$k"
    show_result "$k" "$rc" "$secs"
  done
fi

total=$(($(date +%s) - start_all))
count=${#scripts[@]}
note=""
[ "$kept" = 0 ] || note=", $kept remembered"
if [ "$timed_out" -gt 0 ]; then
  echo "RESULT: TIMEOUT: $timed_out of $count script(s) exceeded their limit ($passed passed, $failed failed, ${total}s$note)"
  exit 2
fi
if [ "$failed" -gt 0 ]; then
  echo "RESULT: FAILED: $failed of $count script(s) failed ($passed passed, ${total}s$note)"
  exit 1
fi
echo "RESULT: ok: $count script(s) passed (${total}s$note)"
exit 0
