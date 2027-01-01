# The shared setup of the newgame check tests (newgame-check-test.sh, newgame-groups-test.sh and newgame-stamp-test.sh):
# sourced, never run on its own. It is not named *-test.sh, so tools/selftest.sh does not run it.
#
#   . "$(dirname "$0")/newgame-check-lib.sh"
#
# The copy is a temp git repo with the check scripts (check.sh, check-par.sh, check-cache.sh, affected.sh and
# newgame-tests.sh) under tools/ and a newgame/ folder with six test files, which make four groups (see GROUP_NAMES).
# GODOT is a stub that logs "import" or "tests-<group>", told apart by the exact files the run is asked for (any other
# list logs "tests-other"), to STUB_LOG and answers as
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

mkdir -p "$repo/tools" "$repo/newgame/scripts" "$repo/newgame/tests" "$repo/packages/puzzle_game/puzzles" "$repo/docs"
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

# The test files and the seconds they took: a 60, b 50, c 20, d 10; "new" has no time yet and counts as 5; t holds a
# cost to a limit. A group is full at 70 s, and the files go longest first to the first group with room: a opens one
# (60), b two (50), c joins b (70, just full), d joins a (70), new opens three. t is timed, so apart.
for name in a b c d new; do echo "check(true)" > "$repo/newgame/tests/test_$name.gd"; done
echo "await smallest(_go_ms, 8.0)" > "$repo/newgame/tests/test_t.gd"
echo "no test" > "$repo/newgame/tests/case.gd"
printf '60000 test_a.gd\n50000 test_b.gd\n20000 test_c.gd\n10000 test_d.gd\n9 test_gone.gd\n1000 test_t.gd\n' \
  > "$repo/newgame/tests/file_times.txt"
git init -q "$repo"
git -C "$repo" add . > /dev/null 2>&1

# The stub names bash directly: by way of env it would cost one process more for each group.
cat > "$tmp/godot" << 'EOF'
#!/bin/bash
case " $* " in
  *" --import "*)
    echo import >> "${STUB_LOG:?}"
    [ "${STUB_MODE:-pass}" = noimport ] && exit 1
    exit 0
    ;;
esac
group=other
filter="$*"
case "${filter##*-- }" in
  "--only=test_a.gd,test_d.gd") group=one ;;
  "--only=test_b.gd,test_c.gd") group=two ;;
  "--only=test_new.gd") group=three ;;
  "--only=test_t.gd") group=timed ;;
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
# ran_all: the import first, then each group exactly once (runs that go at once may log in any order), the timed one
# last.
GROUP_NAMES="one two three timed"
ran_all() {
  [ "$(head -n 1 "$STUB_LOG")" = import ] && [ "$(tail -n 1 "$STUB_LOG")" = tests-timed ] &&
    [ "$(sed '1d;$d' "$STUB_LOG" | LC_ALL=C sort | tr '\n' ' ')" = "tests-one tests-three tests-two " ]
}
# group_cases <group>...: for each group, a failing, a silent and a zero-test answer fails the check without stopping
# the other groups. The stub passes 3 tests a group, so 4 groups make 12; one failing group (1 of 3) leaves 3 * 3 + 2
# = 11, and one silent or zero group leaves 3 * 3 = 9.
group_cases() {
  local group r
  export GODOT="$tmp/godot"
  for group in "$@"; do
    STUB_MODE=fail STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(11 passed,' "$out" && ran_all; then r=0; else r=1; fi
    report "a failed $group group fails the check and is counted, and every group still runs" "$r"

    STUB_MODE=silent STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(9 passed,' "$out" && ran_all; then r=0; else r=1; fi
    report "a $group group with no RESULT line fails the check" "$r"

    STUB_MODE=zero STUB_ON=$group run --no-cache newgame
    if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(9 passed,' "$out" && ran_all; then r=0; else r=1; fi
    report "a $group group that says RESULT: PASS 0 fails the check" "$r"
  done
}
