#!/usr/bin/env bash
# m17 kit1 f5 (owner Q22 A): tools/log-mask.sh and the runner's writers. A home path, a drive path and a flash- worktree or
# log name never reach run.log (run-jobs.sh's note() and result()) or STOP.md (run-stop.sh); the lines the readers parse
# pass the filter unchanged, and tools/wait-run.sh still ends on a DONE line with exit 0 and on a STOPPED line with exit 1.
#
#   bash tools/tests/log-mask-test.sh
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u
cd "$(dirname "$0")/../.." || exit 2
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/log-mask-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0 cases=0
report() { # report <case> <0 passed | 1 failed>
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}
absent() { # absent <case> <file> <text>...: none of the texts is in the file (and the file exists)
  local name=$1 file=$2 t bad=""; shift 2
  for t in "$@"; do grep -qF -- "$t" "$file" 2> /dev/null && bad="$bad [$t]"; done
  if [ -z "$bad" ]; then report "$name" 0; else echo "    still in $file:$bad"; report "$name" 1; fi
}
same() { # same <case> <a> <b>: the two files are equal
  if cmp -s "$2" "$3"; then report "$1" 0; else report "$1" 1; diff "$2" "$3" | sed 's/^/    | /'; fi
}

# (a) the names and paths are masked; the placeholders and ordinary lines are not touched
# The inputs are real values of this machine: the home folder in Unix and Windows form, a drive path with a worktree name.
homeu="$(cygpath -u "$HOME" 2> /dev/null || echo "$HOME")/x"
homew="$(cygpath -w "$HOME" 2> /dev/null || echo "$HOME")\\x"
user="${HOME##*/}"
wtn="flash-$(date +%Y%m%d-%H%M%S)-$$"
wtpath="$(cygpath -m "$tmp" 2> /dev/null || echo "$tmp")/wt-jobs/$wtn/run.dart"
printf '%s\n' "$homeu" "$homew" "$wtpath" \
  'left flash-k1.log here' > "$tmp/a-in.txt"
bash tools/log-mask.sh < "$tmp/a-in.txt" > "$tmp/a-out.txt" 2>&1
absent mask-home-drive-and-flash-names "$tmp/a-out.txt" "$homeu" "$homew" "$user" \
  "$wtn" 'flash-k1.log'
printf '%s\n' 'flash-<job>.log docs/flash-digest.md start at abc1234 on m16' > "$tmp/k-in.txt"
bash tools/log-mask.sh < "$tmp/k-in.txt" > "$tmp/k-out.txt" 2>&1
same mask-keeps-placeholders-and-ordinary-lines "$tmp/k-in.txt" "$tmp/k-out.txt"

# (b) note() and result() of tools/run-jobs.sh, copied as they are, write masked lines into run.log
B="$tmp/batch"; mkdir -p "$B"
eval "$(grep -E '^(note|result)\(\)' tools/run-jobs.sh)"
note "stopped at $homeu in $wtn (flash-k1.log)" > /dev/null
result "STOPPED: $homew" > /dev/null
absent note-result-mask-run-log "$B/run.log" "$homeu" "$homew" "$user" \
  "$wtn" 'flash-k1.log'
if grep -qF 'RESULT: STOPPED: [masked]' "$B/run.log"; then report note-result-keep-the-line 0; else report note-result-keep-the-line 1; fi

# (c) run-stop.sh writes its STOP.md through the filter: a cause with a home path and a log name leaves neither
sb="$tmp/stop/batch"; sw="$tmp/stop/work"; mkdir -p "$sb" "$sw"
seq 1 3 | sed 's/^/2026-12-03 00:00:00 log line /' > "$sb/run.log"
rc=0
bash tools/run-stop.sh "$sb" "$sw" "the job wrote $homeu and flash-k1.log; nothing of this wave is committed" \
  > "$tmp/c-out.txt" 2>&1 || rc=$?
if [ "$rc" = 0 ] && [ -f "$sb/STOP.md" ]; then
  absent stop-md-mask-home-and-log-name "$sb/STOP.md" "$homeu" "$user" 'flash-k1.log'
else
  report stop-md-mask-home-and-log-name 1
  sed 's/^/    | /' "$tmp/c-out.txt"
fi

# (d) the readers: their lines pass the filter unchanged
printf '%s\n' \
  '2026-12-03 10:00:00 start at abc1234 on m16' \
  '2026-12-03 10:05:00 finished: result 0 (12 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 1/2/3/4' \
  '2026-12-03 10:06:00 HAND-FIX k1: apply' \
  '2026-12-03 10:07:00 RESULT: DONE: 3 jobs, 40 min' > "$tmp/d-in.txt"
bash tools/log-mask.sh < "$tmp/d-in.txt" > "$tmp/d-out.txt" 2>&1
same readers-lines-pass-unchanged "$tmp/d-in.txt" "$tmp/d-out.txt"

# wait-run.sh on a run.log written through note() and result(): exit 0 for DONE, 1 for STOPPED (as wait-run-test.sh does)
wait_case() { # wait_case <case> <want exit> <RESULT sentence>
  local rc=0
  B="$tmp/$1"; mkdir -p "$B"
  note "start at abc1234 on m16" > /dev/null
  note "finished: result 0 (12 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 1/2/3/4" > /dev/null
  result "$3" > /dev/null
  env WAIT_STATE_DIR="$tmp/state-$1" FLASH_USAGE_LOG="$tmp/no-usage.tsv" bash tools/wait-run.sh "$B" --max 5 \
    > "$tmp/w-out.txt" 2>&1 || rc=$?
  if [ "$rc" = "$2" ]; then report "$1" 0; else report "$1" 1; echo "    wait-run exit $rc, want $2"; sed 's/^/    | /' "$tmp/w-out.txt"; fi
}
wait_case wait-run-done-exit-0 0 "DONE: 3 jobs, 40 min"
wait_case wait-run-stopped-exit-1 1 "STOPPED: checks failed twice (see run-check.log)"

echo "RESULT: $((cases - fails)) of $cases case(s) passed"
[ "$fails" = 0 ]
