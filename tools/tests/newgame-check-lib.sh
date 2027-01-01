# The shared setup of the newgame check tests (newgame-check-test.sh, newgame-groups-test.sh, newgame-groups2-test.sh
# and newgame-stamp-test.sh): sourced, never run on its own. It is not named *-test.sh, so tools/selftest.sh does not
# run it.
#
#   . "$(dirname "$0")/newgame-check-lib.sh"
#
# The copy is a temp git repo with the check scripts (check.sh, check-par.sh, check-cache.sh, affected.sh and
# newgame-tests.sh) under tools/ and a newgame/ folder. GODOT is a stub that logs "import" or "tests-join",
# "tests-join2", "tests-rally", "tests-shape", "tests-party", "tests-party2", "tests-partyfiles", "tests-race",
# "tests-race2", "tests-house", "tests-town", "tests-rest" and so on (the fifty-six runner groups, told apart by their
# exact filter; any other filter logs "tests-other") to STUB_LOG and answers as
# STUB_MODE says: pass, fail, silent (exit 0, no RESULT line), zero (RESULT: PASS 0) or noimport. STUB_ON=<group>
# limits the bad answer to one group; the others pass.
# A caller gets: report, run, calls, ran_all, group_cases, and the variables tmp, out, repo, rc, fails and cases. The
# caller runs the RESULT lines itself, at the end of its own file.
set -u

cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-newgame-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp"
mkdir -p "$TMPDIR" || exit 2

fails=0
cases=0
out="$tmp/out.txt"
repo="$tmp/repo"

report() { # report <case> <0 passed | 1 failed>
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    sed 's/^/    | /' "$out"
  fi
}

mkdir -p "$repo/tools" "$repo/newgame/scripts" "$repo/packages/puzzle_game/puzzles" "$repo/docs"
# The outside-reads table too: without it affected.sh lets the tools suite read the whole repo.
mkdir -p "$repo/tools/tests" && cp "$src/tools/tests/outside-reads.txt" "$repo/tools/tests/"
for script in check.sh check-par.sh check-cache.sh check-memory.sh affected.sh affected-reads.sh newgame-tests.sh; do
  [ -f "$src/tools/$script" ] && cp "$src/tools/$script" "$repo/tools/$script"
done
echo "config" > "$repo/newgame/project.godot"
echo "script" > "$repo/newgame/scripts/a.gd"
echo "puzzle" > "$repo/packages/puzzle_game/puzzles/boat.json"
echo "guide" > "$repo/docs/guide.md"
echo "packages: {}" > "$repo/pubspec.lock"
echo ".dart_tool/" > "$repo/.gitignore"
git init -q "$repo"
git -C "$repo" add . > /dev/null 2>&1

# The stub names bash directly: by way of env it would cost one process more for each of the fifty-six groups.
cat > "$tmp/godot" << 'EOF'
#!/bin/bash
case " $* " in
  *" --import "*)
    echo import >> "${STUB_LOG:?}"
    [ "${STUB_MODE:-pass}" = noimport ] && exit 1
    exit 0
    ;;
esac
filter="$*"
filter="${filter##*-- }"
[ -n "${STUB_FILTERS:-}" ] && echo "$filter" >> "$STUB_FILTERS"
group=other
case "$filter" in
  "--only=test_join_ --skip=test_join_client,test_join_codec,test_join_counts,test_join_host,test_join_la,test_join_pl,test_join_seats,test_join_server,test_join_sweep,test_join_rally,test_join_whole") group=join ;;
  "--only=test_join_client,test_join_codec,test_join_counts,test_join_host,test_join_la,test_join_pl,test_join_seats,test_join_server,test_join_sweep") group=join2 ;;
  "--only=test_join_rally,test_join_whole") group=join3 ;;
  "--only=test_rally_ --skip=test_rally_d,test_rally_l,test_rally_n,test_rally_s") group=rally ;;
  "--only=test_rally_d,test_rally_l") group=rally2 ;;
  "--only=test_shape_ --skip=test_shape_f,test_shape_l,test_shape_s,test_shape_b,test_shape_c,test_shape_e,test_shape_r") group=shape ;;
  "--only=test_shape_f,test_shape_l,test_shape_s") group=shape2 ;;
  "--only=test_race_ --skip=test_race_party_,test_race_ed,test_race_cu,test_race_ra,test_party_sounds_quiet,test_race_l,test_race_s,test_race_w") group=race ;;
  "--only=test_race_ed") group=race2 ;;
  "--only=test_race_cu,test_race_ra,test_party_sounds_quiet") group=race3 ;;
  "--only=test_race_l,test_race_s,test_race_w") group=race4 ;;
  "--only=test_race_party_ --skip=test_race_party_c,test_race_party_h,test_race_party_f,test_race_party_w,test_party_sounds_whole") group=party ;;
  "--only=test_race_party_c,test_race_party_h") group=party2 ;;
  "--only=test_race_party_f,test_race_party_w,test_party_sounds_whole") group=party3 ;;
  "--only=test_party_ --skip=test_party_phone_page,test_party_phone_s,test_party_phones,test_party_race_page,test_party_random.,test_party_roster,test_party_row,test_party_link_,test_party_phone_g,test_party_rally,test_party_whole,test_party_pull_l,test_party_away,test_party_go_on,test_party_lost_page,test_party_return,test_party_still,test_party_board_town,test_party_end_town,test_party_fresh,test_party_join,test_party_setup,test_party_settings_reach,test_party_title,test_party_evening.,test_party_evening_f,test_party_evening_l,test_party_evening_t,test_party_board_end,test_party_phone_pau,test_party_pull_c,test_party_pull_d,test_party_pull_e,test_party_phone_f,test_party_phone_r,test_party_phone_l,test_party_phone_co,test_party_color_r,test_party_color_p,test_party_phone_d,test_party_lobby,test_party_lot,test_party_host.,test_party_host_g,test_party_host_r,test_party_hosting,test_party_pause,test_party_goal,test_party_phone_m,test_party_phone_t,test_party_flat,test_party_end_a,test_party_end_b,test_party_end_c,test_party_end_f,test_party_shape_pages,test_party_shape_real,test_party_shape_endings,test_party_shape_fit,test_party_shape_parties,test_party_shape_trouble,test_party_shape_puzzles,test_party_sides,test_party_teams,test_party_shape_on,test_party_alone,test_party_random_alone,test_party_remote,test_party_phone_o,test_effects_gate,test_effects_race,test_party_town_,test_party_card,test_party_trophy,test_party_color_h,test_party_moment,test_party_more,test_party_reward_,test_party_layout,test_party_version,test_party_sk,test_effects_moments,test_party_pull_a,test_party_host_save,test_engines,test_music_,test_hosts_,test_party_evening_p,test_party_look,test_party_evening_r,test_party_sounds_off,test_party_sounds_whole,test_party_sounds_quiet") group=partyfiles ;;
  "--only=test_party_board_town,test_party_end_town,test_party_fresh,test_party_join") group=partyfiles8 ;;
  "--only=test_party_board_end,test_party_phone_pau") group=partyfiles14 ;;
  "--only=test_party_pull_c,test_party_pull_d,test_party_pull_e") group=partyfiles15 ;;
  "--only=test_party_phone_f,test_party_phone_r,test_party_phone_l,test_party_phone_co,test_party_color_r,test_party_color_p,test_party_phone_d") group=partyfiles16 ;;
  "--only=test_party_lobby,test_party_lot,test_party_host.,test_party_host_g,test_party_host_r,test_party_hosting,test_party_pause") group=partyfiles17 ;;
  "--only=test_party_goal,test_party_phone_m,test_party_phone_t,test_party_flat,test_party_end_a,test_party_end_b,test_party_end_c,test_party_end_f") group=partyfiles18 ;;
  "--only=test_party_evening.") group=partyfiles10 ;;
  "--only=test_party_evening_f") group=partyfiles11 ;;
  "--only=test_party_evening_l") group=partyfiles12 ;;
  "--only=test_party_evening_t") group=partyfiles13 ;;
  "--only=test_party_pull_l") group=partyfiles6 ;;
  "--only=test_party_away,test_party_go_on,test_party_lost_page,test_party_return,test_party_still") group=partyfiles7 ;;
  "--only=test_party_phone_page,test_party_phone_s,test_party_phones") group=partyfiles2 ;;
  "--only=test_party_race_page,test_party_random.,test_party_roster,test_party_row") group=partyfiles3 ;;
  "--only=test_party_random_alone") group=partyfiles23 ;;
  "--only=test_party_link_,test_party_phone_g,test_party_rally") group=partyfiles4 ;;
  "--only=test_party_whole") group=partyfiles5 ;;
  "--only=test_party_shape_pages,test_party_shape_real,test_party_shape_endings,test_party_shape_fit") group=partyfiles19 ;;
  "--only=test_party_shape_parties,test_party_shape_trouble") group=partyfiles20 ;;
  "--only=test_party_shape_puzzles") group=partyfiles21 ;;
  "--only=test_party_sides,test_party_teams,test_party_shape_on,test_party_alone") group=partyfiles22 ;;
  "--only=test_party_setup,test_party_settings_reach,test_party_title") group=partyfiles9 ;;
  "--only=test_house_ --skip=test_house_m,test_house_town") group=house ;;
  "--only=test_house_m,test_house_town") group=house2 ;;
  "--only=test_town_") group=town ;;
  "--skip=test_join_,test_party_,test_rally_,test_shape_,test_race_,test_house_,test_town_,test_runner,test_title_,test_loop_,test_smooth_,test_speed_,test_start_title,test_model_,test_head_,test_kept_,test_toy_,test_effects_gate,test_effects_moments,test_effects_race,test_engines,test_music_,test_hosts_") group=rest ;;
  "--only=test_runner,test_title_") group=rest2 ;;
  "--only=test_loop_,test_smooth_,test_speed_,test_start_title") group=rest3 ;;
  "--only=test_model_ --skip=test_model_d") group=rest4 ;;
  "--only=test_party_remote,test_party_phone_o,test_effects_gate,test_effects_race") group=partyfiles24 ;;
  "--only=test_party_town_,test_party_card,test_party_trophy,test_party_color_h,test_party_moment,test_party_more") group=partyfiles25 ;;
  "--only=test_party_reward_,test_party_layout,test_party_version") group=partyfiles26 ;;
  "--only=test_party_sk,test_effects_moments") group=partyfiles27 ;;
  "--only=test_party_pull_a,test_party_host_save,test_engines,test_music_") group=partyfiles28 ;;
  "--only=test_hosts_,test_party_evening_p") group=partyfiles29 ;;
  "--only=test_party_look") group=partyfiles30 ;;
  "--only=test_party_evening_r,test_party_sounds_off") group=partyfiles31 ;;
  "--only=test_rally_n,test_rally_s") group=rally3 ;;
  "--only=test_shape_b,test_shape_c,test_shape_e,test_shape_r") group=shape3 ;;
  "--only=test_model_d") group=rest5 ;;
  "--only=test_head_,test_kept_,test_toy_") group=rest6 ;;
esac
echo "tests-$group" >> "${STUB_LOG:?}"
mode="${STUB_MODE:-pass}"
if [ -n "${STUB_ON:-}" ] && [ "$STUB_ON" != "$group" ]; then mode=pass; fi
case "$mode" in
  fail)
    echo "FAIL test_a.gd test_the_rule: got 1, want 2"
    echo "RESULT: FAIL 1 of 3"
    exit 1
    ;;
  silent) echo "SCRIPT ERROR: the runner did not load" ;;
  zero) echo "RESULT: PASS 0" ;;
  *) echo "RESULT: PASS 3" ;;
esac
EOF
chmod +x "$tmp/godot"

export STUB_LOG="$tmp/calls.txt" CHECK_DART=true CHECK_FLUTTER=true
unset CHECK_JOBS CHECK_FAIL_FAST CHECK_SKIP CHECK_CACHE GODOT STUB_MODE
rc=0
run() { # run <check.sh args>: runs the copy, storing rc and the output in $out
  : > "$STUB_LOG"
  rc=0
  (cd "$repo" && bash tools/check.sh "$@") > "$out" 2>&1 || rc=$?
}
calls() { tr '\n' ' ' < "$STUB_LOG" | sed 's/ $//'; }
# ran_all: the import first, then each of the 56 groups exactly once (runs that go at once may log in any order).
GROUP_NAMES="house house2 join join2 join3 party party2 party3 partyfiles partyfiles10 partyfiles11 partyfiles12 partyfiles13 partyfiles14 partyfiles15 partyfiles16 partyfiles17 partyfiles18 partyfiles19 partyfiles2 partyfiles20 partyfiles21 partyfiles22 partyfiles23 partyfiles24 partyfiles25 partyfiles26 partyfiles27 partyfiles28 partyfiles29 partyfiles3 partyfiles30 partyfiles31 partyfiles4 partyfiles5 partyfiles6 partyfiles7 partyfiles8 partyfiles9 race race2 race3 race4 rally rally2 rally3 rest rest2 rest3 rest4 rest5 rest6 shape shape2 shape3 town"
ran_all() {
  [ "$(head -n 1 "$STUB_LOG")" = import ] &&
    [ "$(tail -n +2 "$STUB_LOG" | LC_ALL=C sort | tr '\n' ' ')" = "$(printf 'tests-%s ' $GROUP_NAMES)" ]
}
# group_cases <group>...: for each runner group, a failing, a silent and a zero-test answer fails the check without
# stopping the other groups. The 56 groups are shared out between newgame-groups-test.sh and newgame-groups2-
# to 10-test.sh. The stub passes 3 tests a group, so 56 groups make 168; one failing group (1 of 3)
# leaves 55 * 3 + 2 = 167, and one silent or zero group leaves 55 * 3 = 165.
group_cases() {
  local group r
  export GODOT="$tmp/godot"
  for group in "$@"; do
    STUB_MODE=fail STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(167 passed,' "$out" && ran_all; then r=0; else r=1; fi
    report "a failed $group group fails the check and is counted, and every group still runs" "$r"

    STUB_MODE=silent STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(165 passed,' "$out" && ran_all; then r=0; else r=1; fi
    report "a $group group with no RESULT line fails the check" "$r"

    STUB_MODE=zero STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(165 passed,' "$out" && ran_all; then r=0; else r=1; fi
    report "a $group group that says RESULT: PASS 0 fails the check" "$r"
  done
}
