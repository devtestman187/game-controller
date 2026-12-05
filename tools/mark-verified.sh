#!/usr/bin/env bash
# tools/mark-verified.sh <sha> <review-file>
# The ONLY writer of the pre-push marker (<git-common-dir>/verify-pass/<sha>). Main runs it after the independent
# reviewer subagent (fresh context, read-only, read the raw check output and the diff) returned PASS, and pastes the
# reviewer's answer verbatim into <review-file>, whose last non-blank line must be: RESULT: PASS <full sha>
# The FULL tools/check.sh is the real gate (pre-push only runs the fast format+analyze tier). If the machine check lock
# ($HOME/.thumb-locks/heavy) is held by a live process it fails fast and names the lock instead of waiting.
# It re-runs the check itself, with the result cache on: the re-run is cache lookups of byte-identical passing trees
# (every suite but format and analyze) plus a real format and analyze. So the gate is the reviewer PASS quoting the raw
# "All checks passed" line plus that re-run. Limit: it cannot prove who wrote the file.
set -u
cd "$(dirname "$0")/.." || exit 2
no() { echo "mark-verified REFUSED: $1" >&2; exit 1; }
bad="$(env | cut -d= -f1 | grep -E '^(CHECK_|MACHINE_LOCK_SKIP$)' | tr '\n' ' ')"
[ -z "$bad" ] || no "environment variable(s) set that narrow or skip the check: $bad(unset them)"
sha="${1:-}"; rev="${2:-}"; [ -n "$sha" ] && [ -f "$rev" ] || no "usage: tools/mark-verified.sh <sha> <review-file>"
sha="$(git rev-parse --verify "$sha^{commit}")" || no "bad sha"
[ "$sha" = "$(git rev-parse HEAD)" ] || no "sha is not HEAD"
b="$(git symbolic-ref --short -q HEAD)"; case "$b" in m17|feature/*) ;; *) no "branch $b";; esac
[ -z "$(git status --porcelain)" ] || no "working tree not clean (tracked changes or untracked files; commit or remove them)"
[ "$(tr -d '\r' < "$rev" | grep -v '^[[:space:]]*$' | tail -n 1)" = "RESULT: PASS $sha" ] || no "review file must end with: RESULT: PASS $sha"
grep -q 'All checks passed' "$rev" || no "review file lacks the raw check summary line"
lock="${MACHINE_LOCK_DIR:-$HOME/.thumb-locks/heavy}"
if [ -d "$lock" ]; then
  holder="$(cat "$lock/pid" 2>/dev/null)"
  if [ -z "$holder" ] || kill -0 "$holder" 2>/dev/null; then
    no "the machine check lock $lock is held (pid ${holder:-unknown}: $(cat "$lock/info" 2>/dev/null)); not waiting. Run again when it is free"
  fi
fi
tools/check.sh -j 4 > /dev/null 2>&1 || no "check failed"
d="$(git rev-parse --git-common-dir)/verify-pass"; mkdir -p "$d"
printf 'sha %s\nbranch %s\nreview %s\n' "$sha" "$b" "$(basename "$rev")" > "$d/$sha"
echo "verify marker written for $sha"
