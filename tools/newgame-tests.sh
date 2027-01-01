#!/usr/bin/env bash
# The new game's Godot tests (newgame/tests), the newgame check of tools/check.sh: imports the project, then runs
# tests/run.gd 56 times, AT_ONCE runs at a time (a free place is filled by the next group at once), because
# the runner stops a group at 100 s. Each group takes at most 60 s alone. The groups split the test files by name into
# the families of GROUPS_BY_PREFIX, the race families (the TV's party files, PARTY, and the other test_race_ files), and
# the rest. A family's later runs are named by their prefixes (the *_2, *_3 ... lists) and its first run is everything
# else of the family, so every file, a new one too, is in exactly one group (no listed prefix may start another,
# unless the other's run skips it).
# Runs per family: join 3, the party's files 31, rally 3, shape 3, race 4, the TV's party files 3, house 2, town 1,
# the rest 6 (its later runs are named by REST_2 to REST_6; REST_4's run leaves out what REST_5 names).
# tools/tests/newgame-groups-test.sh checks that each real file is in exactly one of them.
# GODOT names the Godot console program.
#
#   GODOT=<program> bash tools/newgame-tests.sh
#
# Each group's output is kept whole in its own temp file and printed, with the time the group took, in the order of
# the list at the end, as soon as it and every group before it are done. Before the last line stand the ten slowest
# test files, of a failed run too. Exit 0 only when every group prints "RESULT: PASS <n>" with n at least 1 and exit 0; a pass records a hash
# of the suite's inputs (newgame/ and all else its cache key covers) in .dart_tool/newgame-pass. 1 on any failure.
# With GODOT unset: 77 with a "skipped: <why>" line (check.sh prints that as SKIPPED, never as a pass) when those
# inputs are as at the recorded pass, else 1.
set -u

cd "$(dirname "$0")/.." || exit 2
[ -f newgame/project.godot ] || { echo "skipped: no newgame folder"; exit 77; }

# newgame_hash: one hash over the path and content of every input file of the newgame suite that git lists (tracked
# and new untracked ones; a deleted file is left out): the folders of `affected.sh --deps newgame` and the files of
# every cache key (check-cache.sh). It prints nothing outside a git work tree, or when git or affected.sh fails.
newgame_hash() {
  local f folders root="$PWD"
  local -a spec=() files=()
  set -o pipefail # called in $( ), so this and the sourced file stay in that subshell
  git rev-parse --is-inside-work-tree > /dev/null 2>&1 || return 1
  . tools/check-cache.sh || return 1
  folders="$(bash tools/affected.sh --deps newgame)" && [ -n "$folders" ] || return 1
  while IFS= read -r f; do spec+=("$f"); done <<< "$folders"
  while IFS= read -r -d '' f; do
    [ -f "$f" ] && files+=("$f")
  done < <(git ls-files -z -co --exclude-standard -- "${spec[@]}" "${key_files[@]}")
  [ ${#files[@]} -gt 0 ] || return 1
  printf '%s\n' "${files[@]}" | git hash-object --no-filters --stdin-paths |
    paste -d ' ' - <(printf '%s\n' "${files[@]}") | git hash-object --stdin
}

# The hash of the inputs at the last full pass. Without Godot the check may skip only while they still have it.
STAMP=.dart_tool/newgame-pass
before="$(newgame_hash)" || before=""
if [ -z "${GODOT:-}" ]; then
  if [ -n "$before" ] && [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$before" ]; then
    echo "skipped: no Godot program"
    exit 77
  fi
  echo "FAIL newgame: newgame/ differs from the last pass (or none is recorded), or another input of its tests does: set GODOT, or CHECK_SKIP=newgame"
  exit 1
fi
[ -f "$GODOT" ] || { echo "FAIL newgame: GODOT is set but there is no such program"; exit 1; }

# A fresh checkout has no import cache, and the tests need it (class names, fonts).
timeout 120 "$GODOT" --headless --path newgame --import || { echo "FAIL newgame: the import failed"; exit 1; }

# Every group's log, in one folder, removed on exit. A process costs much on Windows, so the work per group is done with
# the shell's own commands where it can be.
logs="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/thumbparty-newgame-XXXXXX")" || exit 2
job_label=()  # one entry per group, in the order of the list
job_filter=() # its runner filters, space-separated (no filter holds a space)
job_log=()    # this and the ones below are set as the group starts and ends
job_pid=()
job_start=()
job_secs=()
job_rc=()
passed=0
failed=0

# Stopping the script (or any exit) kills the runs still going by their process ids and removes the logs.
cleanup() {
  local pid
  local -a left=()
  mapfile -t left < <(jobs -rp)
  for pid in "${left[@]}"; do kill "$pid" 2>/dev/null; done
  for pid in "${left[@]}"; do wait "$pid" 2>/dev/null; done
  rm -rf "$logs"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# add_group <label> <filter>...: puts one run of the runner on the list.
add_group() {
  job_label+=("$1")
  shift
  job_filter+=("$*")
}

# start_group <index>: starts that group in the background, into its own temp log. The runner has its own 100 s
# limit; the timeout is for a Godot that hangs before or after it.
start_group() {
  local i="$1" log="$logs/$1"
  local -a filters=()
  read -ra filters <<< "${job_filter[i]}"
  timeout 150 "$GODOT" --headless --path newgame --script res://tests/run.gd -- "${filters[@]}" > "$log" 2>&1 &
  job_pid[i]=$!
  job_log[i]="$log"
  job_start[i]=$SECONDS
}

# finish_group <label> <log> <Godot exit code>: prints the whole output of one group, then counts it. A group that
# gives no passing result counts as one failure.
finish_group() {
  local label="$1" log="$2" rc="$3" line result="" verdict first total
  local said='^RESULT: (PASS [0-9]+|FAIL [0-9]+ of [0-9]+)'$'\r''?$'
  local -a lines=()
  mapfile -t lines < "$log"
  [ ${#lines[@]} -eq 0 ] || printf '%s\n' "${lines[@]}"
  # check.sh counts a suite from the last line, so the Godot result is said that way too.
  for line in "${lines[@]}"; do
    [[ $line =~ $said ]] && result="${line%$'\r'}"
  done
  read -r _ verdict first _ total <<< "$result"
  if [ "$verdict" = FAIL ]; then
    passed=$((passed + total - first))
    failed=$((failed + (first > 0 ? first : 1)))
    echo "FAIL newgame: the $label gave failing tests"
  elif [ "$verdict" = PASS ] && [ "$rc" = 0 ] && [ "$first" -ge 1 ]; then
    passed=$((passed + first))
  else
    [ "$verdict" = PASS ] && passed=$((passed + first))
    failed=$((failed + 1))
    echo "FAIL newgame: the $label gave no passing result from the test runner (Godot exit $rc)"
  fi
}

# run_groups: runs the whole list, AT_ONCE runs at a time, and prints and counts each group in the order of the list.
run_groups() {
  local next=0 shown=0 running=0 done_pid rc i
  local total=${#job_label[@]}
  while [ "$shown" -lt "$total" ]; do
    while [ "$next" -lt "$total" ] && [ "$running" -lt "$AT_ONCE" ]; do
      start_group "$next"
      next=$((next + 1))
      running=$((running + 1))
    done
    wait -n -p done_pid
    rc=$?
    for ((i = 0; i < next; i++)); do
      [ "${job_pid[i]}" = "$done_pid" ] && [ -z "${job_rc[i]:-}" ] || continue
      job_rc[i]=$rc
      job_secs[i]=$((SECONDS - job_start[i]))
      running=$((running - 1))
    done
    while [ "$shown" -lt "$total" ] && [ -n "${job_rc[shown]:-}" ]; do
      finish_group "${job_label[shown]}" "${job_log[shown]}" "${job_rc[shown]}"
      echo "newgame: the ${job_label[shown]} took ${job_secs[shown]} s"
      shown=$((shown + 1))
    done
  done
}

# slowest_files: the ten test files that took longest, by the runner's TIME lines of every group.
slowest_files() {
  echo "newgame: the ten slowest test files:"
  cat "${job_log[@]}" | tr -d '\r' | awk '$1 == "TIME" && NF == 3 { print $3 " ms " $2 }' | sort -rn | head -n 10
}

# How many runs go at once. Whole runs on a quiet PC with 16 threads: 711 s with 4, 512 s with 6, 419 s with 8. 6 leaves
# room for other work on it. Worked out from the file times of a run with 6: no group takes over about 70 s but FILES_10
# and FILES_13, one long test file each (77 and 73 s), so all stay well under the 100 s a run is stopped at.
AT_ONCE=6

GROUPS_BY_PREFIX=(test_join_ test_party_ test_rally_ test_shape_ test_race_ test_house_ test_town_)
RACE=test_race_
PARTY=test_race_party_
PARTY_2=test_race_party_c,test_race_party_h
PARTY_3=test_race_party_f,test_race_party_w,test_party_sounds_whole
RACE_2=test_race_ed
RACE_3=test_race_cu,test_race_ra,test_party_sounds_quiet
# The party's files that run with a short group of the race's, and so not in the first run of the party's.
AWAY=test_party_sounds_whole,test_party_sounds_quiet
RACE_4=test_race_l,test_race_s,test_race_w
JOIN=test_join_
JOIN_2=test_join_client,test_join_codec,test_join_counts,test_join_host,test_join_la,test_join_pl,test_join_seats,test_join_server,test_join_sweep
JOIN_3=test_join_rally,test_join_whole
FILES=test_party_
FILES_2=test_party_phone_page,test_party_phone_s,test_party_phones
FILES_3=test_party_race_page,test_party_random.,test_party_roster,test_party_row
FILES_4=test_party_link_,test_party_phone_g,test_party_rally
FILES_5=test_party_whole
FILES_6=test_party_pull_l
FILES_7=test_party_away,test_party_go_on,test_party_lost_page,test_party_return,test_party_still
FILES_8=test_party_board_town,test_party_end_town,test_party_fresh,test_party_join
FILES_9=test_party_setup,test_party_settings_reach,test_party_title
FILES_10=test_party_evening.
FILES_11=test_party_evening_f
FILES_12=test_party_evening_l
FILES_13=test_party_evening_t
FILES_14=test_party_board_end,test_party_phone_pau
FILES_15=test_party_pull_c,test_party_pull_d,test_party_pull_e
FILES_16=test_party_phone_f,test_party_phone_r,test_party_phone_l,test_party_phone_co,test_party_color_r,test_party_color_p,test_party_phone_d
FILES_17=test_party_lobby,test_party_lot,test_party_host.,test_party_host_g,test_party_host_r,test_party_hosting,test_party_pause
FILES_18=test_party_goal,test_party_phone_m,test_party_phone_t,test_party_flat,test_party_end_a,test_party_end_b,test_party_end_c,test_party_end_f
FILES_19=test_party_shape_pages,test_party_shape_real,test_party_shape_endings,test_party_shape_fit
FILES_20=test_party_shape_parties,test_party_shape_trouble
FILES_21=test_party_shape_puzzles
FILES_22=test_party_sides,test_party_teams,test_party_shape_on,test_party_alone
FILES_23=test_party_random_alone
FILES_24=test_party_remote,test_party_phone_o,test_effects_gate,test_effects_race
FILES_25=test_party_town_,test_party_card,test_party_trophy,test_party_color_h,test_party_moment,test_party_more
FILES_26=test_party_reward_,test_party_layout,test_party_version
FILES_27=test_party_sk,test_effects_moments
FILES_28=test_party_pull_a,test_party_host_save,test_engines,test_music_
FILES_29=test_hosts_,test_party_evening_p
FILES_30=test_party_look
FILES_31=test_party_evening_r,test_party_sounds_off
# The sounds' files that are of no family run with short groups of the party's files, not in the first run of the rest.
MOVED=test_effects_gate,test_effects_moments,test_effects_race,test_engines,test_music_,test_hosts_
RALLY=test_rally_
RALLY_2=test_rally_d,test_rally_l
RALLY_3=test_rally_n,test_rally_s
SHAPE=test_shape_
SHAPE_2=test_shape_f,test_shape_l,test_shape_s
SHAPE_3=test_shape_b,test_shape_c,test_shape_e,test_shape_r
REST_2=test_runner,test_title_
REST_3=test_loop_,test_smooth_,test_speed_,test_start_title
REST_4=test_model_
REST_5=test_model_d
REST_6=test_head_,test_kept_,test_toy_
# test_house_m (mesh, motion) and test_house_town (town, town_level) are about half of the house tests' time.
HOUSE=test_house_
HOUSE_2=test_house_m,test_house_town
TOWN=test_town_
rest="$(IFS=,; echo "${GROUPS_BY_PREFIX[*]}")"

# Roughly the longest groups come first, by measured times, so that no long one is left to run by itself at the end.
add_group "fifteenth $FILES tests" "--only=$FILES_15"
add_group "twenty-fourth $FILES tests" "--only=$FILES_24"
add_group "fourteenth $FILES tests" "--only=$FILES_14"
add_group "third $FILES tests" "--only=$FILES_3"
add_group "first $PARTY tests" "--only=$PARTY" "--skip=$PARTY_2,$PARTY_3"
add_group "second $RALLY tests" "--only=$RALLY_2"
add_group "second tests without $rest" "--only=$REST_2"
add_group "first $TOWN tests" "--only=$TOWN"
add_group "fourth tests without $rest" "--only=$REST_4" "--skip=$REST_5"
add_group "fifth tests without $rest" "--only=$REST_5"
add_group "sixth tests without $rest" "--only=$REST_6"
add_group "first $HOUSE tests" "--only=$HOUSE" "--skip=$HOUSE_2"
add_group "second $HOUSE tests" "--only=$HOUSE_2"
add_group "sixth $FILES tests" "--only=$FILES_6"
add_group "twenty-eighth $FILES tests" "--only=$FILES_28"
add_group "first $FILES tests" "--only=$FILES" "--skip=$FILES_2,$FILES_3,$FILES_4,$FILES_5,$FILES_6,$FILES_7,$FILES_8,$FILES_9,$FILES_10,$FILES_11,$FILES_12,$FILES_13,$FILES_14,$FILES_15,$FILES_16,$FILES_17,$FILES_18,$FILES_19,$FILES_20,$FILES_21,$FILES_22,$FILES_23,$FILES_24,$FILES_25,$FILES_26,$FILES_27,$FILES_28,$FILES_29,$FILES_30,$FILES_31,$AWAY"
add_group "nineteenth $FILES tests" "--only=$FILES_19"
add_group "twentieth $FILES tests" "--only=$FILES_20"
add_group "twenty-first $FILES tests" "--only=$FILES_21"
add_group "twenty-seventh $FILES tests" "--only=$FILES_27"
add_group "twenty-second $FILES tests" "--only=$FILES_22"
add_group "twenty-third $FILES tests" "--only=$FILES_23"
add_group "sixteenth $FILES tests" "--only=$FILES_16"
add_group "seventeenth $FILES tests" "--only=$FILES_17"
add_group "thirtieth $FILES tests" "--only=$FILES_30"
add_group "eighteenth $FILES tests" "--only=$FILES_18"
add_group "eighth $FILES tests" "--only=$FILES_8"
add_group "ninth $FILES tests" "--only=$FILES_9"
add_group "twenty-fifth $FILES tests" "--only=$FILES_25"
add_group "twenty-sixth $FILES tests" "--only=$FILES_26"
add_group "second $FILES tests" "--only=$FILES_2"
add_group "tenth $FILES tests" "--only=$FILES_10"
add_group "eleventh $FILES tests" "--only=$FILES_11"
add_group "twelfth $FILES tests" "--only=$FILES_12"
add_group "thirty-first $FILES tests" "--only=$FILES_31"
add_group "thirteenth $FILES tests" "--only=$FILES_13"
add_group "first $SHAPE tests" "--only=$SHAPE" "--skip=$SHAPE_2,$SHAPE_3"
add_group "third $SHAPE tests" "--only=$SHAPE_3"
add_group "fifth $FILES tests" "--only=$FILES_5"
add_group "twenty-ninth $FILES tests" "--only=$FILES_29"
add_group "fourth $RACE tests" "--only=$RACE_4"
add_group "first $RALLY tests" "--only=$RALLY" "--skip=$RALLY_2,$RALLY_3"
add_group "third $RALLY tests" "--only=$RALLY_3"
add_group "second $PARTY tests" "--only=$PARTY_2"
add_group "seventh $FILES tests" "--only=$FILES_7"
add_group "first $JOIN tests" "--only=$JOIN" "--skip=$JOIN_2,$JOIN_3"
add_group "fourth $FILES tests" "--only=$FILES_4"
add_group "first $RACE tests" "--only=$RACE" "--skip=$PARTY,$RACE_2,$RACE_3,$RACE_4"
add_group "third $JOIN tests" "--only=$JOIN_3"
add_group "second $SHAPE tests" "--only=$SHAPE_2"
add_group "second $RACE tests" "--only=$RACE_2"
add_group "second $JOIN tests" "--only=$JOIN_2"
add_group "third $RACE tests" "--only=$RACE_3"
add_group "third $PARTY tests" "--only=$PARTY_3"
add_group "first tests without $rest" "--skip=$rest,$REST_2,$REST_3,$REST_4,$REST_6,$MOVED"
add_group "third tests without $rest" "--only=$REST_3"
run_groups
slowest_files

if [ "$failed" = 0 ]; then
  # Recorded only when the inputs did not change during the run. A failed or stopped run never gets here.
  if [ -n "$before" ] && [ "$(newgame_hash)" = "$before" ]; then
    mkdir -p .dart_tool && printf '%s\n' "$before" > "$STAMP" ||
      echo "newgame: could not record the pass (the tests still passed)"
  fi
  echo "+$passed: All tests passed!"
  exit 0
fi
echo "+$passed -$failed: Some tests failed."
exit 1
