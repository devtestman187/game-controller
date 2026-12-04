#!/usr/bin/env bash
# Tests that the parallel check (tools/check-par.sh) prints each cached suite's own age. A suite that
# is a cache hit shows "CACHED <suite> (passed <age>)", and the age must come from that suite's own
# recorded time, even when a later suite is a cache miss (a miss leaves the lookup's epoch empty).
#
#   bash tools/tests/check-cache-epoch-test.sh [path-to-check-par.sh]
#
# The check-par.sh under test defaults to tools/check-par.sh. check.sh is not run: its functions that
# the parallel suites use are stubbed, and cache_lookup is stubbed the way the real one behaves
# (suite "a" hits with an epoch five minutes old, "b" and "c" miss and leave the epoch empty).
# Runs in about a second. Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
src="$(pwd)"
par="${1:-$src/tools/check-par.sh}"
[ -f "$par" ] || { echo "no such file: $par"; exit 2; }
case "$par" in /* | [A-Za-z]:[/\\]*) ;; *) par="$PWD/$par" ;; esac
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-epoch-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

out="$tmp/out.txt"
(
  root="$tmp/repo"
  logs="$tmp/logs"
  mkdir -p "$root/.dart_tool" "$root/pkg" "$logs" || exit 2
  # shellcheck disable=SC1091
  . "$src/tools/check-cache.sh"
  # shellcheck disable=SC1090
  . "$par"

  cache=1
  jobs=2
  skip_reason=""
  run_cmd() { eval "$1"; }
  skipped_by_env() { return 1; }
  print_result() { echo "RAN     $1 (rc $2)"; }
  # Like the real cache_lookup: sets cache_key and cache_epoch (empty on a miss).
  cache_lookup() {
    case "$1" in
      a)
        cache_key="ka"
        cache_epoch=$(($(date +%s) - 300))
        return 0
        ;;
      *)
        cache_key="k$1"
        cache_epoch=""
        return 1
        ;;
    esac
  }
  deferred=("a|pkg|true|x" "b|pkg|true|x" "c|pkg|true|x")
  run_parallel_suites
) > "$out" 2>&1

line="$(grep '^CACHED  a ' "$out")"
if [ -z "$line" ]; then
  fail "the hit suite prints a CACHED line"
elif printf '%s\n' "$line" | grep -q '(passed [0-9]*m ago)'; then
  pass "the hit suite shows its own age in minutes ($line)"
else
  fail "the hit suite shows its own age in minutes (got: $line)"
fi
if grep -q '^RAN     b ' "$out" && grep -q '^RAN     c ' "$out"; then
  pass "the uncached suites ran"
else
  fail "the uncached suites ran"
fi

if [ "$fails" -ne 0 ]; then sed 's/^/    | /' "$out"; exit 1; fi
exit 0
