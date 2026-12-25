# The shared setup of the newgame check tests (newgame-check-test.sh, newgame-groups-test.sh, newgame-groups2-test.sh
# and newgame-stamp-test.sh): sourced, never run on its own. It is not named *-test.sh, so tools/selftest.sh does not
# run it.
#
#   . "$(dirname "$0")/newgame-check-lib.sh"
#
# The copy is a temp git repo with the check scripts (check.sh, check-par.sh, check-cache.sh, affected.sh and
# newgame-tests.sh) under tools/ and a newgame/ folder. GODOT is a stub that logs "import" or "tests-join",
# "tests-join2", "tests-rally", "tests-shape", "tests-party", "tests-party2", "tests-partyfiles", "tests-race",
# "tests-race2" or "tests-rest" (the ten runner groups, told apart by their exact filter; any other filter logs
# "tests-other") to STUB_LOG and answers as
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

cat > "$tmp/godot" << 'EOF'
#!/usr/bin/env bash
case " $* " in
  *" --import "*)
    echo import >> "${STUB_LOG:?}"
    [ "${STUB_MODE:-pass}" = noimport ] && exit 1
    exit 0
    ;;
esac
group=other
case "${*: -2}" in
  "-- --only=test_join_client,test_join_codec,test_join_counts,test_join_host,test_join_party,test_join_seats,test_join_server,test_join_sweep") group=join2 ;;
  "-- --only=test_rally_") group=rally ;;
  "-- --only=test_shape_") group=shape ;;
  "-- --only=test_race_party_c,test_race_party_p,test_race_party_w") group=party2 ;;
  "-- --only=test_race_c,test_race_d,test_race_l,test_race_r") group=race2 ;;
  "-- --only=test_party_") group=partyfiles ;;
  "-- --skip=test_join_,test_party_,test_rally_,test_shape_,test_race_") group=rest ;;
esac
case "${*: -3}" in
  "-- --only=test_join_ --skip=test_join_client,test_join_codec,test_join_counts,test_join_host,test_join_party,test_join_seats,test_join_server,test_join_sweep") group=join ;;
  "-- --only=test_race_party_ --skip=test_race_party_c,test_race_party_p,test_race_party_w") group=party ;;
  "-- --only=test_race_ --skip=test_race_party_,test_race_c,test_race_d,test_race_l,test_race_r") group=race ;;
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
# ran_all: the import first, then each of the ten groups exactly once (the two runs of a pair may log in either order).
ran_all() {
  [ "$(head -n 1 "$STUB_LOG")" = import ] &&
    [ "$(tail -n +2 "$STUB_LOG" | LC_ALL=C sort | tr '\n' ' ')" = "tests-join tests-join2 tests-party tests-party2 tests-partyfiles tests-race tests-race2 tests-rally tests-rest tests-shape " ]
}
# group_cases <group>...: for each runner group, a failing, a silent and a zero-test answer fails the check without
# stopping the other groups. The ten groups are shared out between newgame-groups-test.sh and newgame-groups2-test.sh.
group_cases() {
  local group r
  export GODOT="$tmp/godot"
  for group in "$@"; do
    STUB_MODE=fail STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(29 passed,' "$out" && ran_all; then r=0; else r=1; fi
    report "a failed $group group fails the check and is counted, and every group still runs" "$r"

    STUB_MODE=silent STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(27 passed, ' "$out" && ran_all; then r=0; else r=1; fi
    report "a $group group with no RESULT line fails the check" "$r"

    STUB_MODE=zero STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(27 passed, ' "$out" && ran_all; then r=0; else r=1; fi
    report "a $group group that says RESULT: PASS 0 fails the check" "$r"
  done
}
