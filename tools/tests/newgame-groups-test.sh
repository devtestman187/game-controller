#!/usr/bin/env bash
# Tests the runner groups of the newgame check (tools/newgame-tests.sh, run by tools/check.sh): every test file is in
# exactly one group, the groups run four at a time, and each group's failure, silence or zero-test answer fails the
# check. This file has the first two of those, the three join groups, the third race party group and the sixth group of
# party files; the other twenty-four groups are in newgame-groups2-, 3-, 4- and 5-test.sh, so each script stays inside its
# 120 s limit. The shared setup (the stub, the copy, group_cases) is in newgame-check-lib.sh. The other newgame cases
# are in newgame-check-test.sh.
#
#   bash tools/tests/newgame-groups-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

# The runner is run 30 times (test_party_ in thirteen groups, test_race_ in four and its party files in three, test_join_
# and every other file in three each, test_rally_ and test_shape_ in two each).
group_cases join join2 join3 party3 partyfiles6 partyfiles8

# Every test file is in exactly one group: the filters of one run of all groups, applied to each real file name, and to
# a made-up new one in each family, the way tests/run.gd applies them (--only first, then --skip, both by the start of
# the name).
export STUB_FILTERS="$tmp/filters.txt"
: > "$STUB_FILTERS"
run --no-cache newgame
starts_with_any() { # starts_with_any <name> <comma-separated prefixes>
  local prefix prefixes
  IFS=, read -ra prefixes <<< "$2"
  for prefix in "${prefixes[@]}"; do [[ "$1" == "$prefix"* ]] && return 0; done
  return 1
}
onlys=()
skips=()
while read -r -a words; do
  only="" skip=""
  for word in "${words[@]}"; do
    case "$word" in
      --only=*) only="${word#--only=}" ;;
      --skip=*) skip="${word#--skip=}" ;;
    esac
  done
  onlys+=("$only")
  skips+=("$skip")
done < "$STUB_FILTERS"
names=(test_zz_new.gd test_join_zz_new.gd test_party_zz_new.gd test_rally_zz_new.gd test_shape_zz_new.gd
  test_race_zz_new.gd test_race_party_zz_new.gd)
for path in "$src"/newgame/tests/test_*.gd; do names+=("${path##*/}"); done
wrong=""
for name in "${names[@]}"; do
  count=0
  for i in "${!onlys[@]}"; do
    [ -n "${onlys[i]}" ] && ! starts_with_any "$name" "${onlys[i]}" && continue
    [ -n "${skips[i]}" ] && starts_with_any "$name" "${skips[i]}" && continue
    count=$((count + 1))
  done
  [ "$count" = 1 ] || wrong="$wrong $name:$count"
done
if [ "${#onlys[@]}" = 30 ] && [ "${#names[@]}" -gt 300 ] && [ -z "$wrong" ]; then r=0; else r=1; fi
[ "$r" = 0 ] || echo "groups ${#onlys[@]}, names ${#names[@]}, not in exactly one:$wrong" >> "$out"
report "every test file, and a new one of each family, is in exactly one of the 30 groups" "$r"
unset STUB_FILTERS

# The 30 groups run four at a time, and a free slot is filled at once. The stub's first run sleeps 8 s and every
# other run 1 s: while the slow one runs, the other three slots keep starting groups, and never more than four runs are
# on together. Runs that wait for one another in batches start only four before the slow one ends.
cat > "$tmp/pool-godot" << 'EOF'
#!/usr/bin/env bash
case " $* " in
  *" --import "*) echo import >> "${STUB_LOG:?}"; exit 0 ;;
esac
pause=1 last=end
mkdir "${STUB_LOG:?}.slow" 2> /dev/null && pause=8 last=slow-end
echo start >> "$STUB_LOG"
sleep "$pause"
echo "$last" >> "$STUB_LOG"
echo "RESULT: PASS 3"
EOF
chmod +x "$tmp/pool-godot"
: > "$STUB_LOG"
rc=0
(cd "$repo" && GODOT="$tmp/pool-godot" bash tools/newgame-tests.sh) > "$out" 2>&1 || rc=$?
running=0 most=0 starts=0 before_slow_end=0
while read -r line; do
  case "$line" in
    start) running=$((running + 1)) starts=$((starts + 1)) ;;
    end) running=$((running - 1)) ;;
    slow-end) running=$((running - 1)) before_slow_end=$starts ;;
  esac
  [ "$running" -gt "$most" ] && most=$running
done < "$STUB_LOG"
if [ "$rc" = 0 ] && [ "$(head -n 1 "$STUB_LOG")" = import ] && [ "$starts" = 30 ] && [ "$most" = 4 ] &&
  [ "$before_slow_end" -ge 8 ]; then r=0; else r=1; fi
[ "$r" = 0 ] || echo "starts $starts, most at once $most, started before the slow run ended $before_slow_end" >> "$out"
report "the 30 groups run four at a time, and a free slot is filled without waiting for a slow group" "$r"
timed="$(grep -cE '^newgame: the .+ took [0-9]+ s$' "$out")"
[ "$timed" = 30 ] && r=0 || r=1
report "each of the 30 groups says how long it took" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
