#!/usr/bin/env bash
# Tests the newgame check of tools/check.sh (tools/newgame-tests.sh): the new game's Godot tests. A failed run
# fails the check; with no Godot program the line says "skipped: no Godot program", never PASS; the result cache
# reruns it for any change under newgame/.
#
#   bash tools/tests/newgame-check-test.sh
#
# The copy is a temp git repo with the check scripts and a newgame/ folder. GODOT is a stub that logs "import" or
# "tests-join", "tests-rally", "tests-shape", "tests-party", "tests-party2", "tests-race", "tests-race2" or
# "tests-rest" (the eight runner groups, told apart by their exact filter; any other filter logs "tests-other") to
# STUB_LOG and answers as STUB_MODE says: pass, fail, silent (exit 0, no RESULT line), zero (RESULT: PASS 0) or
# noimport. STUB_ON=<group> limits the bad answer to one group; the others pass.
set -u

cd "$(dirname "$0")/../.." || exit 2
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
for script in check.sh check-par.sh check-cache.sh affected.sh newgame-tests.sh; do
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
  "-- --only=test_join_") group=join ;;
  "-- --only=test_rally_") group=rally ;;
  "-- --only=test_shape_") group=shape ;;
  "-- --only=test_race_party_c,test_race_party_p,test_race_party_w") group=party2 ;;
  "-- --only=test_race_c,test_race_l,test_race_r") group=race2 ;;
  "-- --skip=test_join_,test_rally_,test_shape_,test_race_") group=rest ;;
esac
case "${*: -3}" in
  "-- --only=test_race_party_ --skip=test_race_party_c,test_race_party_p,test_race_party_w") group=party ;;
  "-- --only=test_race_ --skip=test_race_party_,test_race_c,test_race_l,test_race_r") group=race ;;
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
# ran_all: the import first, then each of the eight groups exactly once (the two runs of a pair may log in either order).
ran_all() {
  [ "$(head -n 1 "$STUB_LOG")" = import ] &&
    [ "$(tail -n +2 "$STUB_LOG" | LC_ALL=C sort | tr '\n' ' ')" = "tests-join tests-party tests-party2 tests-race tests-race2 tests-rally tests-rest tests-shape " ]
}
skipped() {
  [ "$rc" = 0 ] && grep -qE '^SKIPPED newgame +\(skipped: no Godot program\)$' "$out" &&
    grep -q '^All checks passed.*Not run: newgame (skipped: no Godot program)\.' "$out" &&
    ! grep -qE '^(PASS|CACHED) +newgame' "$out"
}

run newgame
if skipped; then r=0; else r=1; fi
report "GODOT unset: the line and the summary say skipped, no PASS" "$r"

GODOT="$tmp/no-such-godot" run newgame
if [ "$rc" = 1 ] && grep -q 'FAIL newgame: GODOT is set but there is no such program' "$out" &&
  ! grep -q 'no-such-godot' "$out" && ! grep -qE '^(PASS|CACHED|SKIPPED) +newgame' "$out"; then r=0; else r=1; fi
report "GODOT naming no file: FAIL, exit 1, and the path is not printed" "$r"

run -j 2 newgame
if skipped; then r=0; else r=1; fi
report "no Godot program with -j 2: the same" "$r"

export GODOT="$tmp/godot"
run newgame
if [ "$rc" = 0 ] && grep -qE '^PASS  newgame +\(24 tests,' "$out" && ran_all &&
  ! grep -q 'Not run:' "$out"; then r=0; else r=1; fi
report "a skip is not cached: with Godot it imports, then runs the tests" "$r"

run newgame
if [ "$rc" = 0 ] && grep -qE '^CACHED +newgame' "$out" && [ -z "$(calls)" ]; then r=0; else r=1; fi
report "the same tree again is CACHED" "$r"

# reruns <case> <file>: after a change to the file the tests run again.
reruns() {
  echo "change" >> "$repo/$2"
  run newgame
  if [ "$rc" = 0 ] && ran_all; then r=0; else r=1; fi
  report "$1" "$r"
}
reruns "an edited script under newgame/ reruns it" newgame/scripts/a.gd
reruns "an edited project file under newgame/ reruns it" newgame/project.godot
reruns "a new untracked file under newgame/ reruns it" newgame/scripts/new.gd
reruns "an edited library puzzle, which the tests read, reruns it" packages/puzzle_game/puzzles/boat.json
reruns "an edit to the step's own script reruns it" tools/newgame-tests.sh

echo "change" >> "$repo/docs/guide.md"
run newgame
if grep -qE '^CACHED +newgame' "$out"; then r=0; else r=1; fi
report "an edit outside its inputs stays CACHED" "$r"

STUB_MODE=fail run --no-cache newgame
if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(16 passed,' "$out" &&
  grep -q 'FAIL test_a.gd test_the_rule: got 1, want 2' "$out"; then r=0; else r=1; fi
report "a failing Godot test fails the check and names it" "$r"

STUB_MODE=silent run --no-cache newgame
if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame ' "$out"; then r=0; else r=1; fi
report "exit 0 without a RESULT: PASS line is a failure" "$r"

STUB_MODE=noimport run --no-cache newgame
if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame ' "$out" && [ "$(calls)" = "import" ]; then r=0; else r=1; fi
report "a failed import fails the check and runs no test" "$r"

# The runner is run eight times (test_join_, test_rally_, test_shape_, the test_race_party_ files in two groups, the
# other test_race_ files in two groups, then every other file); each group must pass, and a failing or silent group
# fails the check without stopping the other ones.
for group in join rally shape party party2 race race2 rest; do
  STUB_MODE=fail STUB_ON=$group run --no-cache newgame
  if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(23 passed,' "$out" && ran_all; then r=0; else r=1; fi
  report "a failed $group group fails the check and is counted, and every group still runs" "$r"

  STUB_MODE=silent STUB_ON=$group run --no-cache newgame
  if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(21 passed, ' "$out" && ran_all; then r=0; else r=1; fi
  report "a $group group with no RESULT line fails the check" "$r"

  STUB_MODE=zero STUB_ON=$group run --no-cache newgame
  if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(21 passed, ' "$out" && ran_all; then r=0; else r=1; fi
  report "a $group group that says RESULT: PASS 0 fails the check" "$r"
done

# The eight groups run two at a time (pairs). The stub sleeps 2 s per run, so each pair starts together and ends before
# the next pair starts: the log reads import, then start start end end for each of the four pairs.
cat > "$tmp/pair-godot" << 'EOF'
#!/usr/bin/env bash
case " $* " in
  *" --import "*) echo import >> "${STUB_LOG:?}"; exit 0 ;;
esac
echo start >> "${STUB_LOG:?}"
sleep 2
echo end >> "${STUB_LOG:?}"
echo "RESULT: PASS 3"
EOF
chmod +x "$tmp/pair-godot"
: > "$STUB_LOG"
rc=0
(cd "$repo" && GODOT="$tmp/pair-godot" bash tools/newgame-tests.sh) > "$out" 2>&1 || rc=$?
if [ "$rc" = 0 ] && [ "$(tr '\n' ' ' < "$STUB_LOG")" = "import start start end end start start end end start start end end start start end end " ]; then r=0; else r=1; fi
report "the eight groups run two at a time: import, then four pairs that each start together" "$r"

# A stopped script (TERM) leaves no runner process behind. The stub writes its pid to STUB_HOLD and then sleeps 30 s.
cat > "$tmp/hold-godot" << 'EOF'
#!/usr/bin/env bash
case " $* " in
  *" --import "*) exit 0 ;;
esac
echo $$ >> "${STUB_HOLD:?}"
sleep 30
echo "RESULT: PASS 3"
EOF
chmod +x "$tmp/hold-godot"
export STUB_HOLD="$tmp/hold-pids.txt"
(cd "$repo" && exec env GODOT="$tmp/hold-godot" bash tools/newgame-tests.sh) > "$out" 2>&1 &
spid=$!
for _ in $(seq 1 20); do
  [ -s "$STUB_HOLD" ] && break
  sleep 0.5
done
sleep 1
kill "$spid" 2>/dev/null
wait "$spid" 2>/dev/null
alive=1
for _ in $(seq 1 10); do
  alive=0
  while read -r p; do kill -0 "$p" 2>/dev/null && alive=1; done < "$STUB_HOLD"
  [ "$alive" = 0 ] && break
  sleep 0.5
done
if [ -s "$STUB_HOLD" ] && [ "$alive" = 0 ]; then r=0; else r=1; fi
while read -r p; do kill "$p" 2>/dev/null; done < "$STUB_HOLD"
report "a stopped script leaves no runner process running" "$r"

# With -j the Godot tests are timed and have their own limit, so they end before the suites start side by side.
mkdir -p "$repo/packages/protocol"
echo "name: protocol" > "$repo/packages/protocol/pubspec.yaml"
printf '#!/usr/bin/env bash\necho suite >> "$STUB_LOG"\n' > "$tmp/flutter"
printf '#!/usr/bin/env bash\ncase " $* " in *" --import "*) exit 0 ;; esac\nsleep 2\necho godot-done >> "$STUB_LOG"\necho "RESULT: PASS 3"\n' \
  > "$tmp/slow-godot"
chmod +x "$tmp/flutter" "$tmp/slow-godot"
CHECK_DART="$tmp/flutter" GODOT="$tmp/slow-godot" run -j 4 --no-cache newgame protocol
if [ "$rc" = 0 ] && [ "$(calls)" = "godot-done godot-done godot-done godot-done godot-done godot-done godot-done godot-done suite" ]; then r=0; else r=1; fi
report "with -j it runs alone, before the other suites" "$r"

(cd "$repo" && bash tools/affected.sh newgame/scripts/a.gd) > "$out" 2>&1
if [ "$(tr '\n' ' ' < "$out")" = "newgame tools " ]; then r=0; else r=1; fi
report "affected.sh: a change under newgame/ runs newgame and the tools suite" "$r"

# Godot writes .import files with LF; the repository's own attributes keep them so on a Windows checkout.
git -C "$src" check-attr eol -- newgame/assets/fonts/fredoka/Fredoka-Variable.ttf.import newgame/a.import > "$out" 2>&1
if [ "$(grep -c ': eol: lf$' "$out")" = 2 ]; then r=0; else r=1; fi
report ".import files under newgame/ check out with LF" "$r"

git -C "$src" check-attr eol -- newgame/scripts/pacer.gd other/a.import > "$out" 2>&1
if [ "$(grep -c ': eol: unspecified$' "$out")" = 2 ]; then r=0; else r=1; fi
report "no other file's line ends are set by that rule" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
