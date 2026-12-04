#!/usr/bin/env bash
# Tests tools/brief-check-workers.sh through tools/brief-check.sh, second half: a path outside the
# worktree unless the brief's read: line holds its folder, a .patch file, kill, a negated line or a term
# quoted in backticks (both pass), plain and standing sentences, an ellipsis, non-ASCII text, a sentence
# break, and the worker-cmd rows. The git, variable, file-command, redirect, sed -i, patch and print
# rows are in brief-check-workers-test.sh. Shared helpers are in tools/tests/brief-check-workers-lib.sh.
#   bash tools/tests/brief-check-workers-paths-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
. tools/tests/brief-check-workers-lib.sh
case_ abs-path 1 'FAIL worker j' '1 look at E:/Data/other/shot.png'
case_ abs-path-granted 0 '' 'read: E:/Data/other' '1 look at E:/Data/other/shot.png'
case_ patch-file 1 'FAIL worker j' '1 apply the draft k1.patch'
case_ kill 1 'FAIL worker j' '1 kill the process'
case_ negated-never 0 '' '1 Never run git apply'
case_ negated-do-not 0 '' '1 Do not print anything'
case_ negated-no-print 0 '' '1 No print in tests'
case_ quoted-in-backticks 0 '' '1 Quote the line `git apply` in the report'
case_ plain-add-field 0 '' '1 Add a field'
case_ standing-sentence 0 '' '1 Change files only with Edit. Never use output redirects, VAR=value prefixes, rm, mv, cp, tee, sed -i or git writes'
case_ dots-ellipsis 0 '' '1 Add the field ...'
case_ parent-path 1 'FAIL worker j' '1 look at ../x/shot.png'
case_ non-ascii-no-read 1 'FAIL worker j' '1 — look at D:/Data/other/x.png'
case_ non-ascii-read 0 '' 'read: D:/Data/other' '1 — look at D:/Data/other/x.png'
case_ sentence-break 1 'FAIL worker j' "1 Don't stop. Run git commit the change"
case_ worker-dart-run 1 'FAIL worker-cmd j' '1 Run dart run tools/sim/x.dart'
case_ worker-dart-format 1 'FAIL worker-cmd j' '1 Run dart format lib'
case_ worker-sim-test 0 '' '1 Run bash tools/tests/sim-test.sh'
case_ worker-fmt-sh 0 '' '1 Run bash tools/fmt.sh tools/sim'
case_ worker-dart-run-negated 0 '' '1 Never dart run anything'
case_ worker-dart-run-quoted 0 '' '1 Run the check `dart run tools/sim/x.dart` in the report'
[ "$fails" = 0 ] || exit 1
