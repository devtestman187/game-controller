#!/usr/bin/env bash
# Tests tools/brief-check-workers.sh through tools/brief-check.sh, first half: a numbered do: line that
# asks a worker for something it may not run (git writes, export or VAR=value, rm/mv/cp/tee, a redirect
# to a file, sed -i, patch, print) FAILs as `FAIL worker <job>`. The path, kill, negated, quoted and
# worker-cmd rows are in brief-check-workers-paths-test.sh; the real briefs (k1 k2 k6) in
# brief-check-workers-real-test.sh; the false-hit corpus in brief-check-workers-corpus-test.sh.
# Shared helpers are in tools/tests/brief-check-workers-lib.sh.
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
[ "$fails" = 0 ] || exit 1
