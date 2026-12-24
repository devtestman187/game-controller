#!/usr/bin/env bash
# Tests the ten runner groups of the newgame check (tools/newgame-tests.sh, run by tools/check.sh): each group's
# failure, silence or zero-test answer fails the check, and the groups run two at a time. The shared setup (the stub
# and the copy) is in newgame-check-lib.sh. The other newgame cases are in newgame-check-test.sh.
#
#   bash tools/tests/newgame-groups-test.sh
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

export GODOT="$tmp/godot"

# The runner is run ten times (test_join_ in two groups, test_party_ alone, test_rally_, test_shape_, the test_race_
# party files in two groups, the other test_race_ files in two groups, then every other file); each group must pass,
# and a failing or silent group fails the check without stopping the other ones.
for group in join join2 rally shape party party2 partyfiles race race2 rest; do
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

# The ten groups run two at a time (pairs). The stub sleeps 2 s per run, so each pair starts together and ends before
# the next pair starts: the log reads import, then start start end end for each of the five pairs.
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
if [ "$rc" = 0 ] && [ "$(tr '\n' ' ' < "$STUB_LOG")" = "import start start end end start start end end start start end end start start end end start start end end " ]; then r=0; else r=1; fi
report "the ten groups run two at a time: import, then five pairs that each start together" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
