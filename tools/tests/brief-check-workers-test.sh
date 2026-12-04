#!/usr/bin/env bash
# Tests tools/brief-check-workers.sh through tools/brief-check.sh: a numbered do: line that asks a
# worker for something it may not run (git writes, export or VAR=value, a redirect to a file,
# rm/mv/cp/tee, sed -i, patch, print, kill, a .patch file, a path outside the worktree unless the
# brief's read: line holds its folder) FAILs as `FAIL worker <job>`. A negated line or a term
# quoted in backticks passes. The real briefs (k1 k2 k6) and the false-hit corpus moved to
# brief-check-workers-real-test.sh. Shared helpers are in tools/tests/brief-check-workers-lib.sh.
#   bash tools/tests/brief-check-workers-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
. tools/tests/brief-check-workers-lib.sh
case_ git-apply 1 'FAIL worker j' '1 Run git apply the draft'
case_ git-add 1 'FAIL worker j' '1 Run git add the file'
case_ git-commit 1 'FAIL worker j' '1 Run git commit the change'
case_ git-checkout 1 'FAIL worker j' '1 Run git checkout the branch'
case_ git-restore 1 'FAIL worker j' '1 Run git restore the file'
case_ git-reset 1 'FAIL worker j' '1 Run git reset the file'
case_ git-stash 1 'FAIL worker j' '1 Run git stash the work'
case_ inline-var 1 'FAIL worker j' '1 Run FOO=1 flutter test'
case_ export 1 'FAIL worker j' '1 export K1_DIR'
case_ set-variable 1 'FAIL worker j' '1 set the variable K1_DIR'
case_ env-var 1 'FAIL worker j' '1 write PNGs into env K1_RENDER_DIR'
case_ rm 1 'FAIL worker j' '1 rm the temp file'
case_ mv 1 'FAIL worker j' '1 mv the draft aside'
case_ cp 1 'FAIL worker j' '1 cp the draft aside'
case_ tee 1 'FAIL worker j' '1 tee the output to the log'
case_ redirect 1 'FAIL worker j' '1 Run flutter test > out.txt'
case_ sed-i 1 'FAIL worker j' '1 run sed -i on the file'
case_ patch-p1 1 'FAIL worker j' '1 patch -p1 the draft'
case_ print-call 1 'FAIL worker j' '1 add print(x) to the test'
case_ print-the 1 'FAIL worker j' '1 print the number of rows'
case_ debug-print 1 'FAIL worker j' '1 debugPrint the value'
case_ abs-path 1 'FAIL worker j' '1 look at E:/AI/other/shot.png'
case_ abs-path-granted 0 '' 'read: E:/AI/other' '1 look at E:/AI/other/shot.png'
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
case_ non-ascii-no-read 1 'FAIL worker j' '1 — look at D:/AI/other/x.png'
case_ non-ascii-read 0 '' 'read: D:/AI/other' '1 — look at D:/AI/other/x.png'
case_ sentence-break 1 'FAIL worker j' "1 Don't stop. Run git commit the change"
case_ worker-dart-run 1 'FAIL worker-cmd j' '1 Run dart run tools/sim/x.dart'
case_ worker-dart-format 1 'FAIL worker-cmd j' '1 Run dart format lib'
case_ worker-sim-test 0 '' '1 Run bash tools/tests/sim-test.sh'
case_ worker-fmt-sh 0 '' '1 Run bash tools/fmt.sh tools/sim'
case_ worker-dart-run-negated 0 '' '1 Never dart run anything'
case_ worker-dart-run-quoted 0 '' '1 Run the check `dart run tools/sim/x.dart` in the report'
[ "$fails" = 0 ] || exit 1
