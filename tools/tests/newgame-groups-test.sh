#!/usr/bin/env bash
# Tests the runner groups of the newgame check (tools/newgame-tests.sh, run by tools/check.sh): every test file is in
# exactly one group, the groups run two at a time, and each group's failure, silence or zero-test answer fails the
# check. This file has the first two of those, the two join groups and the third race party group; the other seventeen
# groups are in newgame-groups2-, 3- and 4-test.sh, so each script stays well inside its 120 s limit. The shared setup (the stub, the
# copy, group_cases) is in newgame-check-lib.sh. The other newgame cases are in newgame-check-test.sh.
#
#   bash tools/tests/newgame-groups-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

# The runner is run twenty times (test_party_ in five groups, test_race_ in four and its party files in three,
# test_join_, test_rally_, test_shape_ and every other file in two each).
group_cases join join2 party3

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
if [ "${#onlys[@]}" = 20 ] && [ "${#names[@]}" -gt 300 ] && [ -z "$wrong" ]; then r=0; else r=1; fi
[ "$r" = 0 ] || echo "groups ${#onlys[@]}, names ${#names[@]}, not in exactly one:$wrong" >> "$out"
report "every test file, and a new one of each family, is in exactly one of the twenty groups" "$r"
unset STUB_FILTERS

# The twenty groups run two at a time (pairs). The stub sleeps 2 s per run, so each pair starts together and ends
# before the next pair starts: the log reads import, then start start end end for each of the ten pairs.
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
pairs="$(printf 'start start end end %.0s' 1 2 3 4 5 6 7 8 9 10)"
if [ "$rc" = 0 ] && [ "$(tr '\n' ' ' < "$STUB_LOG")" = "import $pairs" ]; then r=0; else r=1; fi
report "the twenty groups run two at a time: import, then ten pairs that each start together" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
