#!/usr/bin/env bash
# The waits step of tools/check.sh: counts real-time markers per Dart test file and compares the counts with
# the per-file baseline tools/test-waits-baseline.txt (lines: path<TAB>marker<TAB>count). Run from anywhere.
#
#   bash tools/test-waits-lint.sh                  check against the baseline
#   bash tools/test-waits-lint.sh --write-baseline rewrite the baseline from the current counts
#
# Scanned roots: packages/*/test, packages/*/lib/src/testing, controller_app/test, tv_test_app/test.
# Markers everywhere: runAsync(  Stopwatch(  DateTime.now(  sleep(
# Extra markers only in the plain dart-test packages protocol, connection and metrics (real clock there):
#   Future.delayed(  Future<void>.delayed(  .timeout(  Timer(
# Out of scope: lib/ outside lib/src/testing, tv_test_app/integration_test (devices only) and tools/sim.
# A count above the baseline, or a file/marker the baseline lacks, fails. A count below passes with a note.
# The repo root defaults to the parent of tools/; the WAITS_LINT_ROOT variable overrides it (for tests).
# The baseline file is looked up at <root>/tools/test-waits-baseline.txt.
# The last stdout line is "waits lint: ok" or "waits lint: FAILED"; the exit status is 1 on failure.
set -u
export LC_ALL=C

root="${WAITS_LINT_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
baseline="$root/tools/test-waits-baseline.txt"
tab=$'\t'
common=('runAsync(' 'Stopwatch(' 'DateTime.now(' 'sleep(')
extra=('Future.delayed(' 'Future<void>.delayed(' '.timeout(' 'Timer(')

cd "$root" || { echo "waits lint: FAILED (cannot enter $root)"; exit 1; }

tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/waits-lint-XXXXXX")" || { echo "waits lint: FAILED (no temp dir)"; exit 1; }
trap 'rm -rf "$tmp"' EXIT

dirs=()
for d in packages/*/test packages/*/lib/src/testing controller_app/test tv_test_app/test; do
  [ -d "$d" ] && dirs+=("$d")
done

# current counts, unsorted, into $tmp/cur.txt
: > "$tmp/cur.txt"
# One grep per marker set (a grep per file is far too slow on Windows). Each match prints "path:marker";
# no marker contains a colon, so the path is everything before the last colon.
plain=()
for d in "${dirs[@]}"; do
  case "$d" in
    packages/protocol/* | packages/connection/* | packages/metrics/*) plain+=("$d") ;;
  esac
done
scan() { # scan <marker-array-name> dirs...
  local -n arr="$1"
  shift
  [ "$#" -eq 0 ] && return 0
  local pats=() m
  for m in "${arr[@]}"; do pats+=(-e "$m"); done
  grep -rHoF --include='*.dart' "${pats[@]}" -- "$@" 2> /dev/null | LC_ALL=C sort | uniq -c |
    while read -r n rest; do
      printf '%s\t%s\t%s\n' "${rest%:*}" "${rest##*:}" "$n"
    done >> "$tmp/cur.txt"
}
scan common "${dirs[@]}"
scan extra "${plain[@]}"
sort "$tmp/cur.txt" > "$tmp/cur.sorted"

if [ "${1:-}" = "--write-baseline" ]; then
  cp "$tmp/cur.sorted" "$baseline" || { echo "waits lint: FAILED (could not write the baseline)"; exit 1; }
  echo "waits lint: baseline written ($(wc -l < "$tmp/cur.sorted" | tr -d ' ') lines)"
  exit 0
fi

declare -A base=()
if [ -f "$baseline" ]; then
  while IFS="$tab" read -r p m c; do
    c="${c%$'\r'}"
    [ -n "$p" ] && base["$p$tab$m"]="$c"
  done < "$baseline"
fi

msg="wait on a condition (until / a receipt) with a bounded budget; if a real-time wait is truly needed, raise the baseline in the same commit with a one-line reason in the commit body."
bad=0
declare -A seen=()
while IFS="$tab" read -r p m c; do
  [ -z "$p" ] && continue
  key="$p$tab$m"
  seen["$key"]=1
  b="${base[$key]:-0}"
  if [ "$c" -gt "$b" ]; then
    echo "FAIL $p: marker $m baseline $b, found $c"
    bad=$((bad + 1))
  elif [ "$c" -lt "$b" ]; then
    echo "note: $p: marker $m dropped from $b to $c; lower the baseline"
  fi
done < "$tmp/cur.sorted"
for key in "${!base[@]}"; do
  if [ -z "${seen[$key]:-}" ]; then
    p="${key%%$tab*}"
    m="${key#*$tab}"
    echo "note: $p: marker $m dropped from ${base[$key]} to 0; lower the baseline"
  fi
done

if [ "$bad" -gt 0 ]; then
  echo "$msg"
  echo "waits lint: FAILED"
  exit 1
fi
echo "waits lint: ok"
exit 0
