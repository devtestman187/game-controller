#!/usr/bin/env bash
# Tests tools/run-refusals.sh, the runner's use of tools/refusals.dart (guards1 g2): the worker log named in a wrapper
# log, the job's worktree, one REFUSALS.md row per worker run (STOP, COUNTED, zero refusals, UNKNOWN, reruns), the
# run.log notes, refusal-stops.txt, the owner-decision text, the start note, the job park and the leftover park.
#
#   bash tools/tests/run-refusals-test.sh
#
# The stand-in logs are written by the test; the reader is the real tools/refusals.dart. Prints PASS <case> / FAIL <case>.
set -u
cd "$(dirname "$0")/../.." || exit 2
loc=$(pwd)
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-refusals-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
# shellcheck disable=SC1091
. "$loc/tools/run-refusals.sh" || exit 2

fails=0
cases=0
report() { # report <case> <0 passed | 1 failed> [detail]
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1 ${3:-}"; fails=$((fails + 1)); fi
}

B="$tmp/batch"
WORK="$tmp/work"
LOGS="$B"
FLASH_WORKTREES="$tmp/trees"
export FLASH_WORKTREES
mkdir -p "$B" "$WORK"
notes="$tmp/notes.txt"
note() { echo "NOTE: $*" >> "$notes"; }
finding() { echo "FINDING: $*" >> "$notes"; }
parked=()
park() { parked+=("$1"); }
stop() { echo "STOP: $*" >> "$notes"; } # the runner's stop exits; here it only records its cause

mklog() { # mklog <name> <denials json>: the worker log, and the wrapper log naming it (CRLF, as flash prints it)
  printf '{"type": "result", "num_turns": 40, "duration_ms": 60000, "permission_denials": %s}\n' "$2" > "$WORK/$1.log"
  printf 'some output\r\n---- flash: worker exit 0, model m, log %s\r\n' "$WORK/$1.log" > "$LOGS/flash-$1.log"
}
denial() { printf '{"tool_name": "Bash", "tool_input": {"command": "%s"}}' "$1"; }

# 1. A STOP refusal: return 1, the row, the STOP note, the line in refusal-stops.txt.
mklog a "[$(denial 'rm x')]"
rc=0
refusals_scan a "$LOGS/flash-a.log" job || rc=$?
row="| a | job | 1 | 0 | 1 |"
if [ "$rc" = 1 ] && grep -qxF "$row" "$B/REFUSALS.md" && grep -qxF "NOTE: REFUSAL STOP a: rm x" "$notes" &&
  grep -qxF "a: rm x" "$WORK/refusal-stops.txt"; then r=0; else r=1; fi
report "a STOP refusal returns 1, gets its row, a REFUSAL STOP note and a line in refusal-stops.txt" "$r" "(rc $rc)"

# 2. The header is written once, first.
if [ "$(sed -n 1p "$B/REFUSALS.md")" = "| job | kind | total | counted | stop |" ]; then r=0; else r=1; fi
report "REFUSALS.md starts with the header row" "$r"

# 3. COUNTED only: return 0, the row, one counted note without command lines, nothing in refusal-stops.txt.
mklog b "[$(denial 'grep -rn foo lib | head -20')]"
rc=0
refusals_scan b "$LOGS/flash-b.log" job || rc=$?
if [ "$rc" = 0 ] && grep -qxF "| b | job | 1 | 1 | 0 |" "$B/REFUSALS.md" &&
  grep -qxF "NOTE: refusals b: counted 1, stop 0" "$notes" && ! grep -q 'REFUSAL STOP b' "$notes" &&
  ! grep -q '^b:' "$WORK/refusal-stops.txt"; then r=0; else r=1; fi
report "a COUNTED refusal returns 0, gets its row and one counted note, no command line" "$r" "(rc $rc)"

# 3b. A STOP and a COUNTED refusal in one log: return 1, and the counted note states the real stop count.
WORK="$tmp/work-3b" # its own refusal-stops.txt: its m line must not reach the owner-decision text of case 17
mkdir -p "$WORK"
mklog m "[$(denial 'rm x'), $(denial 'grep -rn foo lib | head -20')]"
rc=0
refusals_scan m "$LOGS/flash-m.log" job || rc=$?
if [ "$rc" = 1 ] && grep -qxF "NOTE: refusals m: counted 1, stop 1" "$notes"; then r=0; else r=1; fi
report "a STOP and a COUNTED refusal return 1 and the counted note prints the real stop count" "$r" "(rc $rc)"
WORK="$tmp/work"

# 4. No refusal at all: still a row (zeros, never UNKNOWN), return 0.
mklog c "[]"
rc=0
refusals_scan c "$LOGS/flash-c.log" job || rc=$?
if [ "$rc" = 0 ] && grep -qxF "| c | job | 0 | 0 | 0 |" "$B/REFUSALS.md"; then r=0; else r=1; fi
report "a job with 0 refusals has a row of zeros and returns 0" "$r" "(rc $rc)"

# 5. UNKNOWN, no worker log line in the wrapper log: row UNKNOWN, note, stops file, return 1.
printf 'flash died early\n' > "$LOGS/flash-d.log"
rc=0
refusals_scan d "$LOGS/flash-d.log" job || rc=$?
if [ "$rc" = 1 ] && grep -qxF "| d | job | UNKNOWN | UNKNOWN | UNKNOWN |" "$B/REFUSALS.md" &&
  grep -qxF "NOTE: REFUSAL UNKNOWN d: no worker log line" "$notes" &&
  grep -qxF "d: no worker log line" "$WORK/refusal-stops.txt"; then r=0; else r=1; fi
report "a wrapper log without a worker log line is UNKNOWN (row UNKNOWN, note, stops file) and returns 1" "$r" "(rc $rc)"

# 6. UNKNOWN, a worker log that is not JSON: the row names the log, the three numbers are UNKNOWN.
printf 'not json at all\n' > "$WORK/e.log"
printf -- '---- flash: worker exit 0, model m, log %s\n' "$WORK/e.log" > "$LOGS/flash-e.log"
rc=0
refusals_scan e "$LOGS/flash-e.log" job || rc=$?
if [ "$rc" = 1 ] && grep -qxF "| e | job | UNKNOWN | UNKNOWN | UNKNOWN |" "$B/REFUSALS.md" &&
  grep -q '^NOTE: REFUSAL UNKNOWN e: ' "$notes" && grep -q '^e: ' "$WORK/refusal-stops.txt"; then r=0; else r=1; fi
report "a worker log that is not JSON is UNKNOWN in all three numbers and returns 1" "$r" "(rc $rc)"

# 7. A rerun appends another row.
refusals_scan c "$LOGS/flash-c.log" job
if [ "$(grep -c '^| c | job |' "$B/REFUSALS.md")" = 2 ] && [ "$(grep -c '^| job | kind' "$B/REFUSALS.md")" = 1 ]; then r=0; else r=1; fi
report "a rerun appends a second row and the header stays single" "$r"

# 8. The preflight: no worker log line is UNKNOWN in its row and note, returns 1, but is not a line in refusal-stops.txt
# (flash.sh prints none for it, so every run would end STOPPED).
printf 'preflight ok\n' > "$WORK/run-preflight.log"
rc=0
refusals_scan preflight "$WORK/run-preflight.log" preflight || rc=$?
if [ "$rc" = 1 ] && grep -qxF "| preflight | preflight | UNKNOWN | UNKNOWN | UNKNOWN |" "$B/REFUSALS.md" &&
  grep -qxF "NOTE: REFUSAL UNKNOWN preflight: no worker log line" "$notes" &&
  ! grep -q '^preflight:' "$WORK/refusal-stops.txt"; then r=0; else r=1; fi
report "the preflight's missing worker log line is a row and a note, not a line in refusal-stops.txt" "$r" "(rc $rc)"

# 9. A review's STOP: a row of kind review, its line in refusal-stops.txt, return 1 (the caller parks nothing).
mklog wave1 "[$(denial 'rm review-file')]"
rc=0
refusals_scan wave1 "$LOGS/flash-wave1.log" review || rc=$?
if [ "$rc" = 1 ] && grep -qxF "| wave1 | review | 1 | 0 | 1 |" "$B/REFUSALS.md" &&
  grep -qxF "wave1: rm review-file" "$WORK/refusal-stops.txt"; then r=0; else r=1; fi
report "a review's STOP has a row of kind review and a line in refusal-stops.txt" "$r" "(rc $rc)"

# 10. The worker log line: the LAST one wins, a carriage return is stripped, none gives nothing.
printf -- '---- flash: worker exit 0, model m, log /first.log\n---- flash: worker exit 1, model m, log /second.log\r\n' > "$tmp/two.log"
if [ "$(refusal_worker_log "$tmp/two.log")" = "/second.log" ] && [ -z "$(refusal_worker_log "$tmp/none.log")" ]; then r=0; else r=1; fi
report "refusal_worker_log takes the last worker exit line's log, without a carriage return" "$r"

# 11. The job's worktree: flash.sh's rule (FLASH_WORKTREES, then the log's name without .log).
if [ "$(refusal_tree /some/dir/flash-20260101-job.log)" = "$tmp/trees/flash-20260101-job" ]; then r=0; else r=1; fi
report "refusal_tree is FLASH_WORKTREES plus the worker log's name without .log" "$r"

# 12. The owner-decision text: every line of refusal-stops.txt, the preflight excluded, and cut at 600 characters.
text=$(refusal_stop_text)
want="owner decision: refused commands: a: rm x; d: no worker log line; e: $(sed -n 's/^e: //p' "$WORK/refusal-stops.txt"); wave1: rm review-file"
if [ "$text" = "$want" ]; then r=0; else r=1; fi
report "refusal_stop_text lists job and command of every stop line after 'owner decision: refused commands:'" "$r" "($text)"
printf 'z: rm %s\n' "$(head -c 700 /dev/zero | tr '\0' q)" >> "$WORK/refusal-stops.txt"
if [ "$(refusal_stop_text | wc -c | tr -d ' ')" = 600 ]; then r=0; else r=1; fi
report "refusal_stop_text is cut at 600 characters" "$r"
rm -f "$WORK/refusal-stops.txt"
if [ -z "$(refusal_stop_text)" ]; then r=0; else r=1; fi
report "refusal_stop_text is empty when refusal-stops.txt is absent" "$r"

# 13. The start note, and the earlier run's stops are gone.
echo "old: rm y" > "$WORK/refusal-stops.txt"
refusals_start
if grep -qxF "NOTE: refusals guard: park (guards1)" "$notes" && [ -z "$(refusal_stop_text)" ]; then r=0; else r=1; fi
report "refusals_start notes 'refusals guard: park (guards1)' and clears the earlier run's stops" "$r"

# 14. refusals_park: a STOP parks the job (return 0, parked, note); a clean job is not parked (return 1).
parked=()
rc=0
refusals_park a || rc=$?
if [ "$rc" = 0 ] && [ "${parked[*]}" = a ] && grep -qxF "NOTE: job a parked: refused commands (owner decision)" "$notes"; then r=0; else r=1; fi
report "refusals_park parks a job with a STOP refusal and notes it (owner decision)" "$r" "(rc $rc, parked ${parked[*]:-})"
parked=()
rc=0
refusals_park b || rc=$?
if [ "$rc" = 1 ] && [ ${#parked[@]} = 0 ]; then r=0; else r=1; fi
report "refusals_park parks nothing for a job with only COUNTED refusals" "$r" "(rc $rc)"
parked=()
refusals_park d > /dev/null
if [ "${parked[*]:-}" = d ]; then r=0; else r=1; fi
report "refusals_park parks a job whose result is UNKNOWN" "$r"

# 15. refusals_review: a STOP is a finding and parks nothing; a clean review is not.
: > "$notes"
refusals_review wave1 "$LOGS/flash-wave1.log"
if grep -q '^FINDING: .*wave1' "$notes" && grep -q 'rm review-file' "$notes" && [ ${#parked[@]} = 1 ]; then r=0; else r=1; fi
report "refusals_review writes a finding for a review's STOP and parks nothing" "$r"
: > "$notes"
refusals_review c "$LOGS/flash-c.log"
if ! grep -q '^FINDING' "$notes"; then r=0; else r=1; fi
report "refusals_review writes no finding for a review without refusals" "$r"

# 16. After a normal scan, no row names a path, a log file or a job worktree: no `/`, no `.log`, no `flash-`.
mklog g "[]"
refusals_scan g "$LOGS/flash-g.log" job
if [ "$(grep -c -e '/' -e '\.log' -e 'flash-' "$B/REFUSALS.md")" = 0 ]; then r=0; else r=1; fi
report "REFUSALS.md rows hold no path, no log file name and no flash- worktree name" "$r"

# 16. The leftover park: only the ok jobs whose own allow: holds the file; the siblings stay in ok.
fx="$tmp/fx"
mkdir -p "$fx/tools" "$fx/batch"
printf '#!/usr/bin/env bash\nexit 0\n' > "$fx/tools/debug-leftovers.sh"
B="$fx/batch"
printf 'allow: src/a.dart · batch/lefta-report.md\n' > "$B/lefta.md"
printf 'allow: src/b.dart · lib/dir/\n' > "$B/leftb.md"
printf 'allow: lib/c.dart\n' > "$B/leftc.md"
if job_allows lefta src/a.dart && ! job_allows lefta src/b.dart && job_allows leftb lib/dir/x.dart &&
  ! job_allows leftb lib/dirx/x.dart; then r=0; else r=1; fi
report "job_allows matches an entry equal to the path or a folder holding it, nothing else" "$r"
out_text=$'FAIL leftover src/a.dart:3: // debug\nFAIL leftover lib/dir/y.dart:9: BISECT'
ok=(lefta leftb leftc)
parked=()
cd "$fx" || exit 2 # the folder holding the stand-in tools/debug-leftovers.sh that the park's re-check runs
leftover_park "$out_text" && rc=0 || rc=$?
cd "$loc" || exit 2
if [ "$rc" = 0 ] && [ "${parked[*]}" = "leftb lefta" ] && [ "${ok[*]}" = leftc ] &&
  grep -qxF "NOTE: job lefta parked: debug leftover in src/a.dart" "$notes" &&
  grep -qxF "NOTE: job leftb parked: debug leftover in lib/dir/y.dart" "$notes"; then r=0; else r=1; fi
report "leftover_park parks only the ok jobs whose own allow: holds a leftover file and keeps the others in ok" "$r" "(rc $rc, ok ${ok[*]}, parked ${parked[*]})"
ok=(leftc)
parked=()
cd "$fx" || exit 2
leftover_park $'FAIL leftover src/other.dart:1: // debug' && rc=0 || rc=$?
cd "$loc" || exit 2
if [ "$rc" = 1 ] && [ ${#parked[@]} = 0 ] && [ "${ok[*]}" = leftc ]; then r=0; else r=1; fi
report "leftover_park parks nothing and returns 1 for a leftover file no ok job's allow: holds" "$r" "(rc $rc)"

# 17. Real stops (refusals_scan) leave their lines in refusal-stops.txt; the next start names the lines no stop has
# named yet, only once, and clears both files.
B="$tmp/batch"
: > "$notes"
rm -f "$WORK/refusal-stops.txt" "$WORK/refusal-told.txt"
mklog s1 "[$(denial 'rm x')]"
refusals_scan s1 "$LOGS/flash-s1.log" job || true
refusal_told
mklog s2 "[$(denial 'rm y')]"
refusals_scan s2 "$LOGS/flash-s2.log" job || true
if grep -qxF "s1: rm x" "$WORK/refusal-stops.txt" && grep -qxF "s2: rm y" "$WORK/refusal-stops.txt"; then r=0; else r=1; fi
report "a real stop of each job leaves its line in refusal-stops.txt" "$r" "($(cat "$WORK/refusal-stops.txt"))"
refusals_start
if grep -qxF "STOP: owner decision: refused commands: s2: rm y (noted after the last stop was written)" "$notes" &&
  [ "$(grep -c '^STOP' "$notes")" = 1 ] && [ ! -e "$WORK/refusal-stops.txt" ] && [ ! -e "$WORK/refusal-told.txt" ]; then r=0; else r=1; fi
report "refusals_start stops on the lines no stop has named yet, and clears both files" "$r" "($(cat "$notes"))"

# refusal_tree with FLASH_WORKTREES empty (the file sets it at the top; empty counts as unset): the default is the
# repository's folder name plus -jobs, next to it, and the job's own name. PWD, not pwd, is the form the file reads.
FLASH_WORKTREES=""
got=$(refusal_tree "$tmp/x/a.log")
if [ "$got" = "$(dirname "$PWD")/$(basename "$PWD")-jobs/a" ]; then r=0; else r=1; fi
report "refusal_tree with FLASH_WORKTREES unset is the -jobs folder next to the repository" "$r" "(got $got)"
FLASH_WORKTREES="$tmp/trees"
: > "$notes"
refusals_start
if ! grep -q '^STOP' "$notes"; then r=0; else r=1; fi
report "refusals_start does not stop a second time" "$r"
for how in refusals_end refusal_suffix; do
  : > "$notes"
  printf 'a: rm x
b: rm y
' > "$WORK/refusal-stops.txt"
  "$how" > /dev/null
  echo "c: rm z" >> "$WORK/refusal-stops.txt"
  : > "$notes"
  refusals_start
  if grep -qxF "STOP: owner decision: refused commands: c: rm z (noted after the last stop was written)" "$notes"; then r=0; else r=1; fi
  report "a line noted after $how is the only one the next start names" "$r" "($(cat "$notes"))"
done

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
