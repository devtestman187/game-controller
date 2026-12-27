#!/usr/bin/env bash
# Tests the newgame check of tools/check.sh (tools/newgame-tests.sh): the new game's Godot tests. A failed run
# fails the check; with no Godot program it fails when newgame/ differs from the last pass (or none is recorded),
# and otherwise the line says "skipped: no Godot program", never PASS; the result cache reruns it for any change
# under newgame/.
#
#   bash tools/tests/newgame-check-test.sh
#
# The shared setup (the temp copy, the Godot stub, run and report) is in newgame-check-lib.sh. The 56 runner-group
# cases (failed, silent and zero groups), the four-at-a-time case and the every-file case are in newgame-groups-test.sh
# and newgame-groups2-, 3-, 4-, 5-, 6-, 7- and 8-test.sh, so each script stays well inside its 120 s limit. This file keeps the other cases.
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

# Two parts, so each stays inside its 120 s limit: newgame-check2-test.sh runs this file as part 2.
part="${NEWGAME_CHECK_PART:-1}"

skipped() {
  [ "$rc" = 0 ] && grep -qE '^SKIPPED newgame +\(skipped: no Godot program\)$' "$out" &&
    grep -q '^All checks passed.*Not run: newgame (skipped: no Godot program)\.' "$out" &&
    ! grep -qE '^(PASS|CACHED) +newgame' "$out"
}

# changed: the run failed because nothing shows newgame/ is as it last passed, and said both ways out.
changed() {
  [ "$rc" = 1 ] && grep -qE '^FAIL  newgame ' "$out" && ! grep -qE '^(PASS|CACHED|SKIPPED) +newgame' "$out" &&
    grep -q 'FAIL newgame: newgame/ differs from the last pass (or none is recorded)' "$out" &&
    grep -q 'FAIL newgame: .*set GODOT, or CHECK_SKIP=newgame' "$out"
}

if [ "$part" = 1 ]; then

run newgame
if changed; then r=0; else r=1; fi
report "GODOT unset, no pass recorded: FAIL, exit 1" "$r"

GODOT="$tmp/no-such-godot" run newgame
if [ "$rc" = 1 ] && grep -q 'FAIL newgame: GODOT is set but there is no such program' "$out" &&
  ! grep -q 'no-such-godot' "$out" && ! grep -qE '^(PASS|CACHED|SKIPPED) +newgame' "$out"; then r=0; else r=1; fi
report "GODOT naming no file: FAIL, exit 1, and the path is not printed" "$r"

run -j 2 newgame
if changed; then r=0; else r=1; fi
report "no Godot program with -j 2: the same" "$r"

export GODOT="$tmp/godot"
run newgame
if [ "$rc" = 0 ] && grep -qE '^PASS  newgame +\(168 tests,' "$out" && ran_all &&
  ! grep -q 'Not run:' "$out"; then r=0; else r=1; fi
report "a run without Godot is not cached: with Godot it imports, then runs the tests" "$r"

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

else
export GODOT="$tmp/godot"

# Without Godot a skip is allowed only while newgame/ is as it was at the last pass. GODOT is empty for these runs.
run --no-cache newgame # a pass with Godot
GODOT= run --no-cache newgame
if skipped; then r=0; else r=1; fi
report "a pass, then no Godot and newgame/ unchanged: SKIPPED, --no-cache too" "$r"

echo "change" >> "$repo/newgame/scripts/a.gd"
GODOT= run newgame
if changed; then r=0; else r=1; fi
report "a pass, then a changed newgame/ file and no Godot: FAIL" "$r"

GODOT= run --no-cache newgame
if changed; then r=0; else r=1; fi
report "the same with --no-cache: FAIL" "$r"

STUB_MODE=fail run --no-cache newgame
GODOT= run --no-cache newgame
if changed; then r=0; else r=1; fi
report "a failed run after the change records no pass: still FAIL" "$r"

run --no-cache newgame # a pass with Godot
echo "new" > "$repo/newgame/scripts/untracked.gd"
GODOT= run --no-cache newgame
if changed; then r=0; else r=1; fi
report "a new untracked newgame/ file counts as a change: FAIL" "$r"

STUB_MODE=fail run --no-cache newgame
if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame +\(112 passed,' "$out" && # all 56 groups fail, 2 passed each
  grep -q 'FAIL test_a.gd test_the_rule: got 1, want 2' "$out"; then r=0; else r=1; fi
report "a failing Godot test fails the check and names it" "$r"

STUB_MODE=silent run --no-cache newgame
if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame ' "$out"; then r=0; else r=1; fi
report "exit 0 without a RESULT: PASS line is a failure" "$r"

STUB_MODE=noimport run --no-cache newgame
if [ "$rc" = 1 ] && grep -qE '^FAIL  newgame ' "$out" && [ "$(calls)" = "import" ]; then r=0; else r=1; fi
report "a failed import fails the check and runs no test" "$r"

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
if [ "$rc" = 0 ] && [ "$(calls)" = "$(printf 'godot-done %.0s' {1..56})suite" ]; then r=0; else r=1; fi
report "with -j it runs alone, before the other suites" "$r"

(cd "$repo" && bash tools/affected.sh newgame/scripts/a.gd) > "$out" 2>&1
if [ "$(tr '\n' ' ' < "$out")" = "newgame iospack " ]; then r=0; else r=1; fi
report "affected.sh: a change under newgame/ runs newgame and iospack" "$r"

# Godot writes .import files with LF; the repository's own attributes keep them so on a Windows checkout.
git -C "$src" check-attr eol -- newgame/assets/fonts/fredoka/Fredoka-Variable.ttf.import newgame/a.import > "$out" 2>&1
if [ "$(grep -c ': eol: lf$' "$out")" = 2 ]; then r=0; else r=1; fi
report ".import files under newgame/ check out with LF" "$r"

# Worktrees with the same line ends share passed checks (tools/check-cache.sh hashes the bytes on disk).
git -C "$src" check-attr eol -- newgame/scripts/pacer.gd newgame/a.json packages/a/lib/a.dart docs/a.md > "$out" 2>&1
if [ "$(grep -c ': eol: lf$' "$out")" = 4 ]; then r=0; else r=1; fi
report "every text file checks out with LF" "$r"

git -C "$src" check-attr eol text -- tools/a.ps1 a.bat a.png a.ttf > "$out" 2>&1
if [ "$(grep -c '\.\(ps1\|bat\): eol: crlf$' "$out")" = 2 ] &&
  [ "$(grep -c '\.\(png\|ttf\): text: unset$' "$out")" = 2 ]; then r=0; else r=1; fi
report "Windows scripts keep CRLF, and pictures and fonts are never rewritten" "$r"

# The runner's TIME lines of all groups, the ten slowest first: two groups give 12 files of 100 to 6000 ms, so the
# files of 100 and 200 ms are left out. STUB_BAD makes the second of the two groups fail.
cat > "$tmp/timed-godot" << 'EOF'
#!/usr/bin/env bash
case " $* " in
  *" --import "*) exit 0 ;;
esac
filter="$*"
case "${filter##*-- }" in
  "--only=test_join_rally,test_join_whole")
    for n in 1 2 3 4 5 6; do printf 'TIME test_a%s.gd %s00\r\n' "$n" "$n"; done ;;
  "--only=test_rally_d,test_rally_l")
    for n in 1 2 3 4 5 6; do echo "TIME test_b$n.gd ${n}000"; done
    if [ -n "${STUB_BAD:-}" ]; then echo "RESULT: FAIL 1 of 3"; exit 1; fi ;;
esac
# With a CR, as Godot ends its lines on Windows.
printf 'RESULT: PASS 3\r\n'
EOF
chmod +x "$tmp/timed-godot"
slowest="newgame: the ten slowest test files:
6000 ms test_b6.gd
5000 ms test_b5.gd
4000 ms test_b4.gd
3000 ms test_b3.gd
2000 ms test_b2.gd
1000 ms test_b1.gd
600 ms test_a6.gd
500 ms test_a5.gd
400 ms test_a4.gd
300 ms test_a3.gd"

# 56 groups of 3 tests; the failed group has 2 passed and 1 failed.
timed() { # timed <STUB_BAD> <exit code> <last line> <case>
  rc=0
  (cd "$repo" && STUB_BAD="$1" GODOT="$tmp/timed-godot" bash tools/newgame-tests.sh) > "$out" 2>&1 || rc=$?
  if [ "$rc" = "$2" ] && [ "$(tail -n 12 "$out")" = "$slowest
$3" ]; then r=0; else r=1; fi
  report "$4" "$r"
}
timed "" 0 "+168: All tests passed!" "a passed run ends with the ten slowest files, then its last line"
timed 1 1 "+167 -1: Some tests failed." "a failed run ends with them too"
fi

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
