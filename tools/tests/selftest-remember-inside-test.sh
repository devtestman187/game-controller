#!/usr/bin/env bash
# Tests that a remembered pass (tools/selftest-remember.sh) of a script with a row in tools/tests/inside-reads.txt lasts
# until a file of that row changes, or its own text, or what runs and remembers it; without a row any edit under tools/
# ends it. What the rows may say is in inside-reads-test.sh.
#
#   bash tools/tests/selftest-remember-inside-test.sh
#
# The copy and its four stub scripts come from selftest-remember-lib.sh. a gets a row (its tool tools/a.sh), b none, and
# n one that cannot narrow its whole-repo key, because it has no outside row. Each change is made on a tree where all
# four are remembered, unless the run before it says otherwise.
set -u

. "$(dirname "$0")/selftest-remember-lib.sh"

echo "# tool" > "$repo/tools/a.sh"
printf 'a-test.sh | tools/a.sh | its tool\nn-test.sh | tools/a.sh | its tool\n' > "$repo/tools/tests/inside-reads.txt"
git -C "$repo" add tools 2> /dev/null

run
run -- -j 4
check "with rows too, nothing runs again on the same tree" eval '[ "$(ran)" = "" ] && counted 4'

change tools/note.txt
run
check "an edit of a tool that a's row does not name leaves a remembered, and reruns b, which has no row" \
  eval '[ "$(ran)" = bns ] && counted 1'

change tools/a.sh
run
check "an edit of a's own tool reruns a" eval '[ "$(ran)" = abns ] && [ "$rc" = 0 ]'

change tools/tests/a-test.sh
run
check "an edit of a's own test script reruns a" eval '[ "$(ran)" = abns ] && [ "$rc" = 0 ]'

change docs/a.md
run
check "an edit of a file of a's outside row still reruns a" eval '[ "$(ran)" = ans ] && [ "$rc" = 0 ]'

change tools/selftest.sh
run
check "an edit of the script that runs them reruns a" eval '[ "$(ran)" = abns ] && [ "$rc" = 0 ]'

change tools/check.sh
run
check "an edit of a check file reruns a" eval '[ "$(ran)" = abns ] && [ "$rc" = 0 ]'

run
check "after all that the same tree is remembered again" eval '[ "$(ran)" = "" ]'

echo "tools/a.sh" > "$CTL/a.touch"
change tools/a.sh
run
rm -f "$CTL/a.touch"
run
check "a script that changes its own tool while it runs is not remembered" eval '[[ "$(ran)" == a* ]]'

finish
