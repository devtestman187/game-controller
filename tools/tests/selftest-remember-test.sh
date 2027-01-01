#!/usr/bin/env bash
# Tests the passes tools/selftest.sh remembers per script (tools/selftest-remember.sh): with SELFTEST_PASSES set, a
# script that passed is not run again until a file of its own key changes: here all of tools/, the check files and the
# paths of its row in tools/tests/outside-reads.txt (the whole repo for a * row or no row). Without it every script
# runs. The rows that narrow tools/ are in selftest-remember-inside-test.sh.
#
#   bash tools/tests/selftest-remember-test.sh
#
# The copy and its four stub scripts a, b, s and n come from selftest-remember-lib.sh. Prints PASS <case> / FAIL <case>;
# exits 1 on a failure.
set -u

. "$(dirname "$0")/selftest-remember-lib.sh"

touch "$CTL/a.fail" "$CTL/b.sleep"
run SELFTEST_TIMEOUTS=b-test.sh=2 -- -j 4
first() { [ "$(ran)" = abns ] && [ "$rc" = 2 ] && said '^TIMEOUT tools/tests/b-test.sh' && said '^FAIL  tools/tests/a-test.sh'; }
check "a first run runs every script" first

rm -f "$CTL/a.fail" "$CTL/b.sleep"
run
again() { [ "$(ran)" = ab ] && [ "$rc" = 0 ] && counted 2; }
check "a failed and a timed-out script run again, the passed ones do not" again

run -- -j 4
none() { [ "$(ran)" = "" ] && [ "$rc" = 0 ] && counted 4 && said '^PASS  tools/tests/a-test.sh \(passed [0-9]+[smhd] ago\)$'; }
check "on the same tree nothing runs and every script is counted" none

change docs/a.md
run
row() { [ "$(ran)" = ans ] && counted 1 && said '^PASS  tools/tests/b-test.sh \(passed '; }
check "a change to a file of a's row reruns a, the * script and the rowless one, not b" row

change docs/other.md
run -- -j 4
other() { [ "$(ran)" = ns ] && counted 2; }
check "a change to any other file reruns only the * script and the rowless one" other

change tools/note.txt
run
check "a change under tools/ reruns every script" eval '[ "$(ran)" = abns ]'

change docs/b.md
echo docs/b.md > "$CTL/b.touch"
run -- -j 4
rm -f "$CTL/b.touch"
run
check "a script that changes a file of its row while it runs is not remembered" eval '[[ "$(ran)" == *b* ]]'
run
check "and it is remembered after a run that changes nothing" eval '[ "$(ran)" = "" ]'

git -C "$repo" update-index --assume-unchanged docs/a.md
change docs/a.md
run
check "a file git is told not to look at is never trusted: its scripts run" eval '[[ "$(ran)" == a* ]]'
git -C "$repo" update-index --no-assume-unchanged docs/a.md

run # a is remembered again
git -C "$repo" rm -qf --cached docs/a.md
run
check "a file of its row that git no longer tracks reruns the script" eval '[[ "$(ran)" == a* ]]'
git -C "$repo" add docs/a.md

: > "$RAN_LOG"
(cd "$repo" && bash tools/selftest.sh -j 4) > "$out" 2>&1 || rc=$?
check "without SELFTEST_PASSES every script runs" eval '[ "$(ran)" = abns ]'

check_run() { # check_run <check.sh args>
  : > "$RAN_LOG"
  rc=0
  (cd "$repo" && bash tools/check.sh "$@") > "$out" 2>&1 || rc=$?
}
memory="$repo/.git/check-memory.tsv" # check.sh remembers here, in the copy's temp repo
rm -f "$memory"
check_run tools
change docs/other.md
check_run tools
through() { [ "$(ran)" = ns ] && [ "$rc" = 0 ]; }
check "through check.sh a second run reruns only what the change reaches" through
export SELFTEST_PASSES="$passes" # even one left in the caller's environment
check_run --no-cache tools
unset SELFTEST_PASSES
check "through check.sh --no-cache runs every script" eval '[ "$(ran)" = abns ]'

# A ! row: the script reads git state, which no content key holds, so it is never remembered, nor is the suite.
cp "$repo/tools/tests/n-test.sh" "$repo/tools/tests/w-test.sh"
echo 'w-test.sh | ! | reads git state' >> "$repo/tools/tests/outside-reads.txt"
run
run
check "a script with a ! row is never remembered" eval '[ "$(ran)" = w ]'
rm -f "$memory"
check_run tools
check_run tools
check "through check.sh it runs again on the same tree" eval '[ "$(ran)" = w ] && [ "$rc" = 0 ]'

finish
