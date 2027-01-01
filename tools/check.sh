#!/usr/bin/env bash
# Runs every automated check in the repo and prints one line per check.
# Full output goes to log files; on a failure, the lines that matter are
# printed too. Documented in docs/dev-tools.md.
#
#   tools/check.sh                 # everything
#   tools/check.sh phone tv        # only some checks (names below)
#   tools/check.sh --list          # list the checks
#   tools/check.sh --verbose ...   # also print every check's full output
#   tools/check.sh --fail-fast ... # stop after a failed format or analyze
#   tools/check.sh -j 4 ...        # the suites four at a time (format and analyze run first)
#   tools/check.sh --no-cache ...  # every suite runs (the result cache is on by default; CHECK_CACHE=0 too)
#
# CHECK_ANALYZE_PKGS="packages/a controller_app" limits the analyze check to those folders
# (tools/flash.sh sets it for a job from the job's own files; the runner runs the whole workspace).
# CHECK_FAIL_FAST=1 (the same as --fail-fast): when format or analyze fails, every check
# after it is printed as SKIPPED and none of them runs; off by default.
# CHECK_TEST_CONCURRENCY=N: every flutter test suite runs with --concurrency=N (a whole number of at least 1);
# unset or empty (the default) adds nothing.
# -j N (or -jN, --jobs N, CHECK_JOBS=N): the suites run N at a time, in tools/check-par.sh; format,
# analyze and newgame still run first, serially. The lines print in check order after the run; 1 (the default) is serial.
# GODOT: the Godot console program for the newgame check; without it: FAIL if newgame/ differs from its last pass,
# else "skipped: no Godot program" (SKIPPED, never PASS), the summary says it was not run, and nothing is cached.
# CHECK_SKIP="tools" (names separated by a space or a comma): each named check prints
# "SKIPPED <name> (CHECK_SKIP)" and does not run; it is not a failure. The runner sets it
# to skip the tools suite when no job changed a file under tools/. An unknown name is bad input.
# CHECK_DART and CHECK_FLUTTER: the commands to run (default dart and flutter; the
# self-test stubs them).
# CHECK_LOCK_MAX_S (default 1800): how long the run waits for the machine-wide heavy lock; 0 = no limit.
# CHECK_PUBGET_MAX_S (default 300): the cap on the workspace dart pub get, which runs only when
# .dart_tool/package_config.json is missing; past it the pub get's tree is killed and the run fails; 0 = no limit.
# CHECK_MAX_MIN (default 20) or CHECK_MAX_S (seconds; it wins when set): the wall limit once the lock is ours; 0 = no limit.
# The worst case is the lock wait, then the pub get, then the wall clock, in that order.
# The summary's play-test count is a static count of systestWidgets(, testWidgets( and test( calls in the systest folder
# (CHECK_SYSTEST_DIR names another folder for tools/tests/check-summary-test.sh; a missing one says
# "count not available"). The logs are named by their newest thumbparty-check-* folder, never by a path.
# The tools suite runs the shell self-tests outside tools/tests/runner-suite.txt (SELFTEST_SUITE=rest); the runner
# suite runs the ones listed there (SELFTEST_SUITE=runner). Its cache key covers tools/ and the check files only.
# Checks: format analyze newgame iospack waits protocol connection metrics kit look arena puzzle rally host phone tv godot tools runner
# Exit code: 0 if every check passed, 1 if any failed, 2 for bad arguments
# or a missing tool. Works in Git Bash on Windows and bash on macOS/Linux.
set -u

cd "$(dirname "$0")/.." || exit 2
root="$(pwd)"

# The commands to run: the self-test stubs these, so a case never needs the toolchain.
dart_cmd="${CHECK_DART:-dart}"
flutter_cmd="${CHECK_FLUTTER:-flutter}"

# Fail-fast: after a failed format or analyze, the checks after it don't run.
fail_fast=0
case "${CHECK_FAIL_FAST:-0}" in
  0) ;;
  1) fail_fast=1 ;;
  *)
    echo "CHECK_FAIL_FAST must be 0 or 1, got '$CHECK_FAIL_FAST'" >&2
    exit 2
    ;;
esac

# CHECK_TEST_CONCURRENCY=N: every `flutter test` suite gets --concurrency=N; unset or empty adds nothing.
test_concurrency="${CHECK_TEST_CONCURRENCY:-}"
case "$test_concurrency" in
  '') ;;
  *[!0-9]* | 0*)
    echo "CHECK_TEST_CONCURRENCY must be a whole number of at least 1, got '$test_concurrency'" >&2
    exit 2
    ;;
esac

# name | folder | command | what it covers
checks=(
  "format|.|bash tools/fmt-check.sh|code formatting (120 columns, from analysis_options.yaml)"
  "analyze|.|dart analyze --fatal-infos ${CHECK_ANALYZE_PKGS:-}|static analysis of the whole workspace (infos fail, as on CI); CHECK_ANALYZE_PKGS limits it to some folders"
  "newgame|.|bash tools/newgame-tests.sh|the new game's Godot tests (newgame/tests; GODOT names the Godot console program)"
  "iospack|.|bash tools/tests/ios-pack-test.sh|the committed iPhone pack is the one made from newgame/"
  "waits|.|bash tools/test-waits-lint.sh|real-time waits in Dart tests, counted per file against tools/test-waits-baseline.txt"
  "protocol|packages/protocol|dart test|messages and codec"
  "connection|packages/connection|dart test|server, client, game host (real sockets on localhost)"
  "metrics|packages/metrics|dart test|analytics counters, sessions, report"
  "kit|packages/game_kit|flutter test|the session loop, modules and hosting settings"
  "look|packages/toy_look|flutter test|the look package: palettes, Look setting, type, theme, shapes, shaders and fallback"
  "arena|packages/test_game|flutter test|the Arena game's rules and view"
  "puzzle|packages/puzzle_game|flutter test|Shape Race rules, view and snapshots"
  "rally|packages/rally_game|flutter test|Wind-Up Rally track, sim rules and session"
  "host|packages/party_host|flutter test|the host service, host screens, sound and stats"
  "phone|controller_app|flutter test|the phone app's widget tests"
  "tv|tv_test_app|flutter test|the TV app's widget tests"
  "godot|packages/godot_host|flutter test|the Godot host package (gate, channel, fallback)"
  "tools|.|SELFTEST_LOCK_WAIT=1800 SELFTEST_SUITE=rest SELFTEST_SKIP=ios-pack-test.sh bash tools/selftest.sh -j 4|shell tool self-tests (tools/tests/*-test.sh) outside the runner list and iospack, four at once"
  "runner|.|SELFTEST_LOCK_WAIT=1800 SELFTEST_SUITE=runner bash tools/selftest.sh -j 4|frozen-runner script self-tests (tools/tests/runner-suite.txt)"
)

# Runs one check's command, with the toolchain hooks swapped in for the commands
# that name dart or flutter; anything else runs as written.
run_cmd() { # <the check's command>
  case "$1" in
    dart\ *) eval "\"$dart_cmd\" ${1#dart }" ;;
    flutter\ test*) eval "\"$flutter_cmd\" ${1#flutter }${test_concurrency:+ --concurrency=$test_concurrency}" ;;
    flutter\ *) eval "\"$flutter_cmd\" ${1#flutter }" ;;
    # The format step: under the self-test stub (CHECK_DART set) the stub gets the plain folder form.
    "bash tools/fmt-check.sh")
      if [ -n "${CHECK_DART:-}" ]; then
        eval "\"$dart_cmd\" format --output=none --set-exit-if-changed controller_app tv_test_app packages assets"
      else
        eval "$1"
      fi
      ;;
    *) eval "$1" ;;
  esac
}

# selected <name>: 0 when the check was asked for, or when no check name was given.
selected() {
  local w
  [ ${#wanted[@]} = 0 ] && return 0
  for w in "${wanted[@]}"; do [ "$w" = "$1" ] && return 0; done
  return 1
}

# skipped_by_env <name>: 0 when CHECK_SKIP names the check.
skipped_by_env() {
  case " $skip_list " in
    *" $1 "*) return 0 ;;
  esac
  return 1
}

# systest_count: the play-test count for the summary line, the systestWidgets(, testWidgets( and test( call
# lines summed over the systest folder's *_test.dart files (counted from the source, with no test run needed).
systest_count() {
  local dir="${CHECK_SYSTEST_DIR:-packages/party_host/test/systest}" f n=0
  if [ ! -d "$dir" ]; then
    echo "count not available"
    return 0
  fi
  for f in "$dir"/*_test.dart; do
    [ -f "$f" ] || continue
    n=$((n + $(grep -cE '^[[:space:]]*(systestWidgets|testWidgets|test)\(' "$f")))
  done
  echo "$n"
}

# print_result <name> <rc> <secs> <log>: the check's PASS or FAIL line, the lines that matter from a
# failed log, and the whole log with -v. A failure is added to failed. Shared by the serial and parallel runs.
print_result() {
  local name="$1" rc="$2" secs="$3" log="$4" count detail=""
  # "+262: All tests passed!" → 262 tests. Progress lines use \r, so split on it.
  count="$(tr '\r' '\n' < "$log" | grep -oE '\+[0-9]+(: All tests passed| -[0-9]+: Some tests failed)' | tail -1 | grep -oE '^\+[0-9]+' | tr -d '+')"
  [ -n "$count" ] && detail="$count tests, "
  if [ $rc = 0 ]; then
    # Tests that could not look are in no count of passes, and nobody opens the log of a pass: how many, and which.
    [ "$name" = newgame ] && detail+="$(sed -nE 's/^newgame: SKIPPED ([0-9]+) .*/\1 skipped, /p' "$log")"
    printf 'PASS  %-11s (%s%ss)\n' "$name" "$detail" "$secs"
    [ "$name" = newgame ] && tr -d '\r' < "$log" | grep -E '^(SKIP test_|WARNING newgame: )' | sed 's/^/      /'
  elif [ "$name" = newgame ] && [ $rc = 77 ]; then
    # Nothing to run it with: no failure, but said here and in the summary, and never recorded in the cache.
    detail="$(grep -m 1 '^skipped: ' "$log" | tr -d '\r')"
    not_run+=" Not run: $name ($detail)."
    printf 'SKIPPED %-11s (%s)\n' "$name" "$detail"
  else
    failed+=("$name")
    [ -n "$count" ] && detail="$count passed, "
    printf 'FAIL  %-11s (%sexit %s, %ss)  log: %s.log in the newest thumbparty-check-* folder under the system temp dir\n' \
      "$name" "$detail" "$rc" "$secs" "$name"
    tr '\r' '\n' < "$log" | grep -E "$interesting" | grep -vE '^\s+(dart:|package:)' | awk '!seen[$0]++' | head -40 | sed 's/^/      /'
  fi
  if [ $verbose = 1 ]; then sed 's/^/      | /' "$log"; fi
}

# run_check <name> <folder> <command>: runs one check in turn, or prints SKIPPED after a failed format or analyze.
run_check() {
  local name="$1" dir="$2" cmd="$3" log start rc secs
  if [ -n "$skip_reason" ]; then
    printf 'SKIPPED %s (%s)\n' "$name" "$skip_reason"
    return 0
  fi
  if [ "$cache" = 1 ] && cache_lookup "$name"; then cached_line "$name"; return 0; fi
  log="$logs/$name.log"
  start=$(date +%s)
  (cd "$root/$dir" && run_cmd "$cmd") > "$log" 2>&1 < /dev/null &
  wait $! # a wait, so the guard trap (tune4 K4) runs at once and kills this suite
  rc=$?
  secs=$(($(date +%s) - start))
  print_result "$name" "$rc" "$secs" "$log"
  if [ "$cache" = 1 ] && [ $rc = 0 ]; then cache_record_if_same "$name" "$cache_key"; fi
  if [ $rc != 0 ] && [ $fail_fast = 1 ]; then
    case "$name" in
      format | analyze) skip_reason="$name failed" ;;
    esac
  fi
}

verbose=0
wanted=()
cache=1; [ "${CHECK_CACHE:-1}" = 0 ] && cache=0 # 0 turns the result cache off (--no-cache too)
jobs="${CHECK_JOBS:-1}" # the suites at once; 1 runs them serially
while [ $# -gt 0 ]; do
  arg="$1"
  shift
  case "$arg" in
    -v | --verbose) verbose=1 ;;
    -f | --fail-fast) fail_fast=1 ;;
    --no-cache) cache=0 ;;
    -j | --jobs)
      if [ $# = 0 ]; then
        echo "$arg needs the number of suites to run at once (try --help)" >&2
        exit 2
      fi
      jobs="$1"
      shift
      ;;
    -j*) jobs="${arg#-j}" ;;
    -l | --list)
      for c in "${checks[@]}"; do
        IFS='|' read -r name dir cmd about <<< "$c"
        printf '%-11s %-22s %s\n' "$name" "$dir" "$about"
      done
      exit 0
      ;;
    -h | --help) sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)
      echo "Unknown option: $arg (try --help)" >&2
      exit 2
      ;;
    *) wanted+=("$arg") ;;
  esac
done

# The job count: a whole number of at least 1 (from -j, or CHECK_JOBS when no -j is given).
case "$jobs" in
  '' | *[!0-9]* | 0)
    echo "The job count must be a whole number of at least 1, got '$jobs' (-j or CHECK_JOBS)" >&2
    exit 2
    ;;
esac
if [ "$jobs" -gt 1 ]; then
  if [ ! -f "$root/tools/check-par.sh" ]; then
    echo "tools/check-par.sh is missing (it runs the suites for -j $jobs)" >&2
    exit 2
  fi
  . "$root/tools/check-par.sh"
fi

if [ "$cache" = 1 ] && [ -f "$root/tools/check-cache.sh" ]; then . "$root/tools/check-cache.sh"; else cache=0; unset SELFTEST_PASSES; fi

# Every name asked for must exist.
for w in ${wanted[@]+"${wanted[@]}"}; do
  found=0
  for c in "${checks[@]}"; do [ "${c%%|*}" = "$w" ] && found=1; done
  if [ $found = 0 ]; then
    echo "Unknown check: $w (try --list)" >&2
    exit 2
  fi
done

# CHECK_SKIP: the names to skip, with commas read as spaces; every name must exist.
skip_list="${CHECK_SKIP:-}"
skip_list="${skip_list//,/ }"
for s in $skip_list; do
  found=0
  for c in "${checks[@]}"; do [ "${c%%|*}" = "$s" ] && found=1; done
  if [ $found = 0 ]; then
    echo "Unknown check in CHECK_SKIP: $s (try --list)" >&2
    exit 2
  fi
done

for tool in "$dart_cmd" "$flutter_cmd"; do
  if ! command -v "$tool" > /dev/null 2>&1; then
    echo "$tool isn't on the PATH (set CHECK_DART or CHECK_FLUTTER)." >&2
    echo "See docs/building.md (One-time toolchain)." >&2
    exit 2
  fi
done

logs="${TMPDIR:-${TEMP:-/tmp}}/thumbparty-check-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$logs" || exit 2

# Machine-wide heavy-step lock (L26, m17 two lines): wait while another line's check/smoke/verify-batch runs.
# Taken before the wall clock below starts, so the wait never eats the run's time. CHECK_LOCK_MAX_S (default 1800)
# bounds the wait: past it "FAIL check: waited <N>s ..." and exit 1. Release: guard_script's EXIT trap calls
# machine_lock_release (tools/proc-lib.sh guard_exit); without proc-lib.sh, machine_lock's own EXIT trap does.
if [ -f "$root/tools/machine-lock.sh" ]; then
  . "$root/tools/machine-lock.sh"
  lock_max=${CHECK_LOCK_MAX_S:-1800}
  case "$lock_max" in '' | *[!0-9]*) lock_max=1800 ;; esac
  if ! MACHINE_LOCK_MAX_S=$lock_max machine_lock check.sh; then
    echo "FAIL check: waited ${MACHINE_LOCK_WAITED:-?}s for the heavy lock held by ${MACHINE_LOCK_HOLDER_INFO:-unknown}" >&2
    exit 1
  fi
fi

# Packages resolved before format and analyze: in a fresh worktree .dart_tool/package_config.json is missing, so
# format reports nearly every file "Changed" and analyze cannot find package:flutter. Only then, and only when
# format or analyze will run, the workspace pub get runs once (the dart command, so the self-test stub counts).
# It runs after the lock is ours (the pub cache is shared) and before the wall clock below, so it never eats the cap.
# A check skipped by CHECK_SKIP does not count: with both skipped, no pub get runs.
if [ ! -f "$root/.dart_tool/package_config.json" ] && { { selected format && ! skipped_by_env format; } || { selected analyze && ! skipped_by_env analyze; }; }; then
  # CHECK_PUBGET_MAX_S (default 300) caps the pub get, so a hung resolve cannot hold the lock; rc 124 = timed out.
  pubget_max=${CHECK_PUBGET_MAX_S:-300}
  case "$pubget_max" in '' | *[!0-9]*) pubget_max=300 ;; esac
  # The pub get runs in the background and is polled once a second, so an INT or TERM during it reaches this shell
  # (a foreground child would hold the signal until it ends). Then the pub get's tree is killed and the lock freed.
  # The cap works the same way: past pubget_max seconds the tree is killed and rc is 124 (0 = no limit).
  [ -f "$root/tools/proc-lib.sh" ] && . "$root/tools/proc-lib.sh"
  pubget_stop() { # pubget_stop <exit code>: stop the pub get tree, free the heavy lock, exit
    if declare -F tree_kill > /dev/null; then tree_kill "$pubget_pid"; else kill "$pubget_pid" 2> /dev/null; fi
    machine_lock_release 2> /dev/null
    exit "$1"
  }
  pubget_rc=0
  pubget_timed_out=0
  pubget_pid=""
  trap 'pubget_stop 130' INT
  trap 'pubget_stop 143' TERM
  (cd "$root" && "$dart_cmd" pub get) > "$logs/pub-get.log" 2>&1 < /dev/null &
  pubget_pid=$!
  pubget_waited=0
  while kill -0 "$pubget_pid" 2> /dev/null; do
    if [ "$pubget_max" -gt 0 ] && [ "$pubget_waited" -ge "$pubget_max" ]; then
      if declare -F tree_kill > /dev/null; then tree_kill "$pubget_pid"; else kill "$pubget_pid" 2> /dev/null; fi
      pubget_timed_out=1
      break
    fi
    sleep 1
    pubget_waited=$((pubget_waited + 1))
  done
  wait "$pubget_pid" 2> /dev/null || pubget_rc=$?
  [ "$pubget_timed_out" = 1 ] && pubget_rc=124
  trap - INT TERM # back to machine-lock's EXIT trap only, before guard_script
  if [ "$pubget_rc" != 0 ]; then
    if [ "$pubget_rc" = 124 ]; then
      echo "FAIL check: dart pub get timed out after ${pubget_max}s, so format and analyze cannot run (log: pub-get.log in $logs)" >&2
    else
      echo "FAIL check: dart pub get failed, so format and analyze cannot run (log: pub-get.log in $logs)" >&2
    fi
    sed 's/^/      /' "$logs/pub-get.log" | head -20 >&2
    exit 1
  fi
fi

# CHECK_MAX_MIN (default 20): a wall limit for the run itself (it starts once the lock is ours); past it every suite
# is killed and the run exits 1. An EXIT/INT/TERM trap kills the children's trees and frees the lock
# (tools/proc-lib.sh, tune4 K4; without that file: no guard).
GUARD_MAX_MIN=${CHECK_MAX_MIN:-20}
case "$GUARD_MAX_MIN" in '' | *[!0-9]*) GUARD_MAX_MIN=20 ;; esac
if [ -f "$root/tools/proc-lib.sh" ]; then
  . "$root/tools/proc-lib.sh"
  guard_script check.sh "${CHECK_MAX_S:-$((GUARD_MAX_MIN * 60))}"
fi

# The lines worth showing from a failed run: test names that failed, the expectation lines, compile and analyzer
# errors, files that need formatting. The FAIL lines of a failed shell suite (tools/selftest.sh prints
# "FAIL  <script>" and "  FAIL <case>") are kept, so the failing script and case show here and in STOP.md.
interesting='\[E\]|Expected:|Actual:|Which:|Error:|error -|warning -|info -|Changed |Some tests failed|Failed to load|Exception|Test failed|^ *FAIL[ :]|^ *TIMEOUT[ :]'

# merge_due: 0 when one full run would execute both the tools and the runner suite (no check names given, neither
# skipped, no cache hit for either; --no-cache counts as no hit). Then one selftest over every script runs under the
# tools name (SELFTEST_SUITE unset): two pools one after the other lose the tail of each. Sets runner_key.
merged_cmd="env -u SELFTEST_SUITE SELFTEST_LOCK_WAIT=1800 SELFTEST_SKIP=ios-pack-test.sh bash tools/selftest.sh -j 4"
runner_key=""
merge=0
merge_due() {
  [ ${#wanted[@]} = 0 ] && [ -z "$skip_reason" ] || return 1
  skipped_by_env tools && return 1
  skipped_by_env runner && return 1
  if [ "$cache" = 1 ]; then
    cache_lookup tools && return 1
    cache_lookup runner && return 1
    runner_key="$cache_key"
  fi
  return 0
}

failed=()
not_run="" # the summary's words for a check that found nothing to run with
skip_reason=""
deferred=() # the suites that check-par.sh runs at once after format and analyze (-j above 1)
start_all=$(date +%s)
for c in "${checks[@]}"; do
  IFS='|' read -r name dir cmd about <<< "$c"
  selected "$name" || continue
  if [ "$name" = tools ] && merge_due; then
    merge=1
    cmd="$merged_cmd"
    c="$name|$dir|$cmd|$about"
  fi
  # The runner suite is covered by the merged tools run: no line yet, no slot (its line prints after the run).
  if [ "$name" = runner ] && [ $merge = 1 ]; then continue; fi
  # newgame stays serial too: its tests are timed, and the runner's limit leaves little room beside other suites.
  if [ "$jobs" -gt 1 ] && [ "$name" != format ] && [ "$name" != analyze ] && [ "$name" != newgame ]; then
    deferred+=("$c")
    continue
  fi
  if skipped_by_env "$name"; then
    printf 'SKIPPED %s (CHECK_SKIP)\n' "$name"
    continue
  fi
  run_check "$name" "$dir" "$cmd"
done
if [ "$jobs" -gt 1 ]; then
  run_parallel_suites
fi
# The runner suite's line after a merged run: it passed with tools (its key is recorded on its own), or tools failed.
if [ $merge = 1 ]; then
  tools_failed=0
  for f in ${failed[@]+"${failed[@]}"}; do [ "$f" = tools ] && tools_failed=1; done
  if [ $tools_failed = 1 ]; then
    echo "SKIPPED runner (run with tools, which failed)"
  else
    printf 'PASS  %-11s (run with tools)\n' runner
    if [ "$cache" = 1 ]; then cache_record_if_same runner "$runner_key"; fi
  fi
fi

total=$(($(date +%s) - start_all))
plays="Play tests (systest, static count of systestWidgets(, testWidgets( and test( calls in packages/party_host/test/systest): $(systest_count)."
if [ ${#failed[@]} = 0 ]; then
  echo "All checks passed (${total}s, ${cached:-0} cached).$not_run Logs: newest thumbparty-check-* folder under the system temp dir. $plays"
  exit 0
fi
echo "${#failed[@]} failed: ${failed[*]} (${total}s, ${cached:-0} cached).$not_run Logs: newest thumbparty-check-* folder under the system temp dir. $plays"
exit 1
