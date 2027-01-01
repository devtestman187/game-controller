#!/usr/bin/env bash
# Tests the groups of the newgame check (tools/newgame-tests.sh, run by tools/check.sh): every test file is in exactly
# one group and none is overfull, the groups run six at a time and the timed ones alone at the end, each group's
# failure, silence or zero-test answer fails the check, and what it says at the end about skipped tests and slow groups.
# The shared setup (the stub, the copy, group_cases) is in newgame-check-lib.sh. The other newgame cases are in
# newgame-check-test.sh.
#
#   bash tools/tests/newgame-groups-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

# The made-up files' groups, worked out by hand in newgame-check-lib.sh.
(cd "$repo" && bash tools/newgame-tests.sh --groups) > "$out" 2>&1
want="group 1|test_a.gd,test_d.gd
group 2|test_b.gd,test_c.gd
group 3|test_new.gd
timed group 1|test_t.gd"
[ "$(cat "$out")" = "$want" ] && r=0 || r=1
report "the longest files first, each into the first group with room; an unknown file counts, a deleted one does not" "$r"

group_cases $GROUP_NAMES

# The real files: each in exactly one group, the ones that hold a cost to a limit in the timed groups, and no group
# over 70 s of the recorded times (5 s for a file with none) unless it is one long file. A new file needs no list.
(cd "$src" && bash tools/newgame-tests.sh --groups) > "$out" 2>&1
wrong="$(cd "$src/newgame/tests" && awk -F'|' '
  FILENAME == ARGV[1] { split($0, part, " "); ms[part[2]] = part[1]; next }
  {
    sum = 0
    count = split($2, files, ",")
    for (i = 1; i <= count; i++) {
      print "file " files[i] ($1 ~ /^timed/ ? " timed" : "")
      sum += (files[i] in ms) ? ms[files[i]] : 5000
    }
    if (count > 1 && sum > 70000) print "overfull " $1 " " sum
  }' file_times.txt "$out" | LC_ALL=C sort |
  diff - <(for f in test_*.gd; do
    if grep -q 'smallest(' "$f"; then echo "file $f timed"; else echo "file $f"; fi
  done | LC_ALL=C sort))"
files="$(ls "$src"/newgame/tests/test_*.gd | wc -l)"
if [ "$files" -gt 300 ] && [ -z "$wrong" ]; then r=0; else r=1; fi
[ "$r" = 0 ] || printf '%s files; < is in the groups, > is in the folder:\n%s\n' "$files" "$wrong" >> "$out"
report "every real test file is in exactly one group, the timed ones apart, and no group is overfull" "$r"

# A run's output gives the times anew, for the files that are there, in order of name. A stopped run has no line for the
# files after the stop (c, d and t here): they keep the time they had.
cp "$repo/newgame/tests/file_times.txt" "$tmp/times.txt"
printf 'TIME test_b.gd 7\r\nPASS test_b.gd test_x\nTIME test_zz_gone.gd 5\nTIME test_a.gd 1234\n' > "$tmp/log.txt"
(cd "$repo" && bash tools/newgame-tests.sh --times "$tmp/log.txt" && cat newgame/tests/file_times.txt) > "$out" 2>&1
[ "$(cat "$out")" = "1234 test_a.gd
7 test_b.gd
20000 test_c.gd
10000 test_d.gd
1000 test_t.gd" ] && r=0 || r=1
report "--times writes the times of a log, and a file it does not name keeps its own" "$r"
echo "no times here" > "$tmp/log.txt"
rc=0
(cd "$repo" && bash tools/newgame-tests.sh --times "$tmp/log.txt") > "$out" 2>&1 || rc=$?
if [ "$rc" = 1 ] && [ "$(wc -l < "$repo/newgame/tests/file_times.txt")" = 5 ]; then r=0; else r=1; fi
report "a log with no times fails and leaves the recorded ones" "$r"
cp "$tmp/times.txt" "$repo/newgame/tests/file_times.txt"

# What a pass says at the end: the skipped tests of all groups together, and a group over the limit, here 1 s. Nobody
# opens the log of a passed check, so check.sh says both, each skipped test by its name.
cat > "$tmp/end-godot" << 'EOF'
#!/bin/bash
case " $* " in
  *" --import "*) exit 0 ;;
  *"test_new.gd"*)
    sleep 3
    printf 'SKIP test_new.gd test_x: no screen\r\nSKIP test_new.gd test_y: no screen\r\nSKIPPED 2\r\n'
    ;;
  *"test_t.gd"*) printf 'SKIP test_t.gd test_z: no renderer\r\nSKIPPED 1\r\n' ;;
esac
printf 'RESULT: PASS 3\r\n'
EOF
chmod +x "$tmp/end-godot"
sed 's/^SLOW_S=100$/SLOW_S=1/' "$src/tools/newgame-tests.sh" > "$repo/tools/newgame-tests.sh"
rc=0
(cd "$repo" && GODOT="$tmp/end-godot" bash tools/newgame-tests.sh) > "$out" 2>&1 || rc=$?
if [ "$rc" = 0 ] && grep -q '^newgame: SKIPPED 3 tests that could not look$' "$out" &&
  grep -qE '^WARNING newgame: the group 3 took [0-9]+ s, ' "$out" &&
  [ "$(tail -n 1 "$out")" = "+12: All tests passed!" ]; then r=0; else r=1; fi
report "the skipped tests are counted, never as passed, and a slow group is named" "$r"
GODOT="$tmp/end-godot" run --no-cache newgame
if [ "$rc" = 0 ] && grep -qE '^PASS  newgame +\(12 tests, 3 skipped, [0-9]+s\)$' "$out" &&
  [ "$(grep -A 3 '^PASS  newgame' "$out" | tail -n 3)" = "      SKIP test_new.gd test_x: no screen
      SKIP test_new.gd test_y: no screen
      SKIP test_t.gd test_z: no renderer" ] &&
  grep -qE '^      WARNING newgame: the group 3 took [0-9]+ s, ' "$out"; then r=0; else r=1; fi
report "the check's line for a pass has the number of skipped tests, and under it their names and the slow group" "$r"
cp "$src/tools/newgame-tests.sh" "$repo/tools/newgame-tests.sh"

# Eleven long files more, two of them timed: 12 groups side by side and 3 timed ones. The stub's first run sleeps 8 s
# and every other run 1 s: while the slow one runs, the other five places keep starting groups, and never more than
# six runs are on together. Runs that wait for one another in batches start only six before the slow one ends. The
# timed groups start when nothing else runs.
for n in 1 2 3 4 5 6 7 8 9 t1 t2; do
  case "$n" in t*) text="await smallest(x)" ;; *) text="check(true)" ;; esac
  echo "$text" > "$repo/newgame/tests/test_long_$n.gd"
  echo "70000 test_long_$n.gd" >> "$repo/newgame/tests/file_times.txt"
done
cat > "$tmp/pool-godot" << 'EOF'
#!/usr/bin/env bash
case " $* " in
  *" --import "*) echo import >> "${STUB_LOG:?}"; exit 0 ;;
  *"test_long_t"* | *"test_t.gd"*) start=timed-start ;;
  *) start=start ;;
esac
pause=1 last=end
mkdir "${STUB_LOG:?}.slow" 2> /dev/null && pause=8 last=slow-end
echo "$start" >> "$STUB_LOG"
sleep "$pause"
echo "$last" >> "$STUB_LOG"
echo "RESULT: PASS 3"
EOF
chmod +x "$tmp/pool-godot"
: > "$STUB_LOG"
rc=0
(cd "$repo" && GODOT="$tmp/pool-godot" bash tools/newgame-tests.sh) > "$out" 2>&1 || rc=$?
running=0 most=0 starts=0 before_slow_end=0 timed=0 together=0
while read -r line; do
  case "$line" in
    start) running=$((running + 1)) starts=$((starts + 1)) ;;
    timed-start)
      [ "$running" = 0 ] || together=$((together + 1))
      running=$((running + 1)) timed=$((timed + 1))
      ;;
    end) running=$((running - 1)) ;;
    slow-end) running=$((running - 1)) before_slow_end=$starts ;;
  esac
  [ "$running" -gt "$most" ] && most=$running
done < "$STUB_LOG"
if [ "$rc" = 0 ] && [ "$(head -n 1 "$STUB_LOG")" = import ] && [ "$starts" = 12 ] && [ "$most" = 6 ] &&
  [ "$before_slow_end" -ge 8 ]; then r=0; else r=1; fi
[ "$r" = 0 ] || echo "starts $starts, most at once $most, started before the slow run ended $before_slow_end" >> "$out"
report "the groups run six at a time, and a free slot is filled without waiting for a slow group" "$r"
if [ "$timed" = 3 ] && [ "$together" = 0 ]; then r=0; else r=1; fi
[ "$r" = 0 ] || echo "timed $timed, of them beside another run $together" >> "$out"
report "each timed group runs alone, after all the others" "$r"
[ "$(grep -cE '^newgame: the .+ took [0-9]+ s$' "$out")" = 15 ] && r=0 || r=1
report "each group says how long it took" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
