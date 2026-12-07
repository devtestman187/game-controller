#!/usr/bin/env bash
# tune4 K-e: tools/proc-mask.sh on the proc-sweep lines the runner writes into run.log (committed, owner Q12): an ORPHAN or
# OLD line keeps its kind, pid, name and age and loses its command line; any other line has its flash-* worktree names and
# its absolute, home or drive paths masked, and tools/run-jobs.sh pipes the sweep through the filter.
#
#   bash tools/tests/proc-mask-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/proc-mask-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
# The inputs are real values of this machine: the home folder and a worktree path with a worktree name.
homeu="$(cygpath -u "$HOME" 2> /dev/null || echo "$HOME")"
wtn="flash-$(date +%Y%m%d-%H%M%S)-$$"
wtpath="$(cygpath -m "$tmp" 2> /dev/null || echo "$tmp")/wt-jobs/$wtn/run.dart"

fails=0 cases=0
report() { cases=$((cases + 1)); if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails + 1)); sed 's/^/    | /' "$tmp/out.txt"; fi; }

bash tools/proc-mask.sh > "$tmp/out.txt" 2>&1 <<EOT
ORPHAN 92988 bash 4s "C:/Program Files/Git/usr/bin/bash.exe" -c "source $homeu/.claude/x"
OLD 104 dart 900s $wtpath
proc-sweep: 2 process(es) listed (0 orphaned flutter_tester/dart)
EOT
if grep -Fxq 'ORPHAN 92988 bash 4s [masked]' "$tmp/out.txt" && grep -Fxq 'OLD 104 dart 900s [masked]' "$tmp/out.txt" &&
  grep -Fxq 'proc-sweep: 2 process(es) listed (0 orphaned flutter_tester/dart)' "$tmp/out.txt"; then r=0; else r=1; fi
report "(a) ORPHAN and OLD lines keep kind, pid, name and age and end in [masked]; the summary line is unchanged" "$r"

sed 's#flutter_tester/dart##g' "$tmp/out.txt" > "$tmp/clean.txt"
if [ -s "$tmp/out.txt" ] && ! grep -q '/' "$tmp/clean.txt" && ! grep -q '\\' "$tmp/clean.txt" && ! grep -q 'flash-' "$tmp/clean.txt" &&
  ! grep -q 'Users' "$tmp/clean.txt"; then r=0; else r=1; fi
report "(b) the output is not empty and holds no slash, backslash, flash- or Users (flutter_tester/dart in the summary is the only slash)" "$r"

bash tools/proc-mask.sh > "$tmp/out.txt" 2>&1 <<EOT
proc-sweep: see $homeu/flash-1.log and $wtn here
EOT
if grep -Fxq 'proc-sweep: see [masked] and [masked] here' "$tmp/out.txt"; then r=0; else r=1; fi
report "(c) a summary-style line: an absolute path and a flash-* name are each replaced by [masked]" "$r"

n=$(grep -c 'proc-mask.sh' tools/run-jobs.sh)
line=$(grep 'proc-mask.sh' tools/run-jobs.sh)
echo "count=$n line=$line" > "$tmp/out.txt"
if [ "$n" = 1 ] && [[ "$line" == *proc-sweep.sh* ]] && [[ "$line" == *'note "proc-sweep: $l"'* ]]; then r=0; else r=1; fi
report "(d) tools/run-jobs.sh pipes the sweep through proc-mask.sh on exactly one line, which also holds proc-sweep.sh and note \"proc-sweep: \$l\"" "$r"

echo "proc-mask-test: $cases case(s), $fails failed"
[ "$fails" = 0 ]
