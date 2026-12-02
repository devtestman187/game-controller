#!/usr/bin/env bash
# Tests the pause after a wave (tools/run-wave.sh pause_after_wave): with RUN_PAUSE_AFTER_WAVE=1 the run pauses after
# a non-last wave, except when that wave's review report exists and its Counts line says must 0 (no must found).
#   bash tools/tests/run-pause-test.sh
set -u
for v in $(compgen -e | grep -E "^RUN_"); do unset "$v"; done # the caller's RUN_* settings
cd "$(dirname "$0")/../.." || exit 2
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-pause-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0
chk() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: got '$2' want '$3'"; fails=$((fails + 1)); fi; }
stop() { echo "stop: $*" >> "$tmp/log"; return 7; }
sed -n '/^pause_after_wave()/,/^}/p' tools/run-wave.sh > "$tmp/f.sh"
. "$tmp/f.sh"
WAVES=(a b c)
RUN_PAUSE_AFTER_WAVE=1
B="$tmp/with"
mkdir -p "$B" "$tmp/none"

# 1. the wave review found no must: the run goes on, no stop
printf '## Summary\n\nreview\n\nCounts: must 0, should 4, could 6.\n' > "$B/wave1-review-report.md"
pause_after_wave 1; chk must-0-no-pause "$?" 0
# 2. the same rule with the other Counts form (`0 must`)
printf '## Summary\n\nreview\n\nCounts: 0 must, 0 should, 3 could.\n' > "$B/wave1-review-report.md"
pause_after_wave 1; chk must-0-other-form-no-pause "$?" 0
# 3. the wave review found a must: the run pauses after wave 1
printf '## Summary\n\nreview\n\nCounts: must 1, should 5, could 4.\n' > "$B/wave1-review-report.md"
: > "$tmp/log"
pause_after_wave 1; chk must-1-pauses "$?" 7
grep -q '^stop: PAUSED after wave 1' "$tmp/log"; chk must-1-names-wave "$?" 0
# 4. no review report (or none readable): the run pauses
B="$tmp/none"
: > "$tmp/log"
pause_after_wave 1; chk no-report-pauses "$?" 7
[ "$fails" = 0 ] || exit 1
