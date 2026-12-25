# The shared setup of the check-cache tests (check-cache-test.sh, check-cache-fail-test.sh,
# check-cache-keys-test.sh, check-cache-missing-test.sh, check-cache-par-test.sh,
# check-cache-rename-test.sh): sourced, never run on its own. It is not named *-test.sh,
# so tools/selftest.sh does not run it.
#
# The copy is a temp git repo: check.sh, check-par.sh, check-cache.sh, affected.sh, affected-reads.sh and proc-lib.sh
# (the wall limit, CHECK_MAX_S) under tools/, and
# package folders with path dependencies: connection and kit depend on protocol, host on connection, arena
# on kit; look, metrics, puzzle, phone and tv depend on nothing. The dart and flutter stubs (CHECK_DART,
# CHECK_FLUTTER) log "<folder> <args>" to STUB_LOG; STUB_FAIL_SUITE names the folder whose test fails; STUB_HANG_SUITE names the one whose test never ends.
# A caller gets: set_env, run, calls, ran, cached, cache_rows, edit, prime, report, finish, and the
# variables repo, cache, out, SUITES, ALL. A test file starts from a fresh copy, so a case that needs a
# filled cache calls prime first (a run whose result no case asserts).
set -u

cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 2
src="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/check-cache-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp/tmp" # check.sh keeps its per-check logs here, removed with $tmp
mkdir -p "$TMPDIR" || exit 2

fails=0
cases=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

# report <case> <0 passed | 1 failed>: on a failure, show what check.sh printed.
report() {
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then
    pass "$1"
  else
    fail "$1"
    sed 's/^/    | /' "$out"
  fi
}

# finish: the RESULT line and the exit code, as the last line of a test file.
finish() {
  if [ "$fails" -gt 0 ]; then
    echo "RESULT: $fails of $cases case(s) failed"
    exit 1
  fi
  echo "RESULT: ok: $cases case(s) passed"
  exit 0
}

out="$tmp/out.txt"
repo="$tmp/repo"
cache="$repo/.git/check-memory.tsv" # the memory every worktree of the copy shares
SUITES="protocol connection metrics kit look arena puzzle host phone tv"
ALL="arena connection host kit look metrics phone protocol puzzle tv" # the same ten, sorted

# The copy: the check scripts under tools/ and a git repo (the key reads the tree through git).
mkdir -p "$repo/tools"
for script in check.sh check-par.sh check-cache.sh check-memory.sh affected.sh affected-reads.sh proc-lib.sh; do
  [ -f "$src/tools/$script" ] && cp "$src/tools/$script" "$repo/tools/$script"
done
git init -q "$repo"

# mk_pkg <folder> [dependency folder...]: a package with a pubspec.yaml (path dependencies) and a lib file.
mk_pkg() {
  local dir="$repo/$1" dep
  local name
  name="$(basename "$1")"
  shift
  mkdir -p "$dir/lib" "$dir/test"
  {
    echo "name: $name"
    echo "dependencies:"
    for dep in "$@"; do
      echo "  $(basename "$dep"):"
      echo "    path: ../$(basename "$dep")"
    done
  } > "$dir/pubspec.yaml"
  echo "// $name" > "$dir/lib/$name.dart"
}
mk_pkg packages/protocol
mk_pkg packages/connection packages/protocol
mk_pkg packages/metrics
mk_pkg packages/game_kit packages/protocol
mk_pkg packages/toy_look
mk_pkg packages/test_game packages/game_kit
mk_pkg packages/puzzle_game
mk_pkg packages/party_host packages/connection
mk_pkg controller_app
mk_pkg tv_test_app
echo "packages: {}" > "$repo/pubspec.lock"

# The stubs: a format or analyze call passes; a test call passes, or fails for STUB_FAIL_SUITE.
cat > "$tmp/stub-body.sh" <<'FIXTURE'
echo "$(basename "$PWD") $*" >> "${STUB_LOG:?}"
case "${1:-}" in
  format | analyze) rc=0 ;;
  *)
    if [ "$(basename "$PWD")" = "${STUB_HANG_SUITE:-none}" ]; then sleep 120; fi # STUB_HANG_SUITE: this suite never ends
    if [ "$(basename "$PWD")" = "${STUB_FAIL_SUITE:-none}" ]; then
      echo "+1 -1: Some tests failed."
      echo "  Expected: the stub's rule"
      rc=1
    else
      echo "+1: All tests passed!"
      rc=0
    fi
    ;;
esac
exit "$rc"
FIXTURE
for tool in dart flutter; do
  printf '#!/usr/bin/env bash\n. "$(dirname "$0")/stub-body.sh"\n' > "$tmp/$tool"
  chmod +x "$tmp/$tool"
done

set_env() { # set_env [NAME=value ...]: a fresh stub environment, then these overrides
  unset CHECK_JOBS CHECK_FAIL_FAST CHECK_SKIP CHECK_CACHE
  export STUB_LOG="$tmp/calls.txt" CHECK_DART="$tmp/dart" CHECK_FLUTTER="$tmp/flutter" STUB_FAIL_SUITE=none STUB_HANG_SUITE=none
  for assignment in "$@"; do export "$assignment"; done
}

rc=0
run() { # run <check.sh args>: runs the copy on the stubs, storing rc and the output in $out
  : > "$STUB_LOG"
  rc=0
  bash "$repo/tools/check.sh" "$@" > "$out" 2>&1 || rc=$?
}
prime() { # prime: a plain run of all ten suites, so the cache is full before the case's own steps
  set_env
  run $SUITES
}
calls() { wc -l < "$STUB_LOG" | tr -d ' '; } # how many stub calls ran, format and analyze included
suite_of() { # suite_of <folder>: the check.sh suite name of a package folder
  case "$1" in
    game_kit) echo kit ;;
    toy_look) echo look ;;
    test_game) echo arena ;;
    puzzle_game) echo puzzle ;;
    party_host) echo host ;;
    controller_app) echo phone ;;
    tv_test_app) echo tv ;;
    *) echo "$1" ;;
  esac
}
ran() { # the suites whose test stub ran, sorted
  awk '$2 == "test" { print $1 }' "$STUB_LOG" | while read -r folder; do suite_of "$folder"; done |
    sort | tr '\n' ' ' | sed 's/ $//'
}
cached() { # the suites the output marks CACHED, sorted
  grep -E '^CACHED ' "$out" | awk '{ print $2 }' | sort | tr '\n' ' ' | sed 's/ $//'
}
cache_rows() { grep -cE "^[a-z]+"$'\t'"[0-9a-f]{40}"$'\t'"[0-9]+$" "$cache" 2> /dev/null; }
edit() { # edit <file under the copy>: appends a comment, so the tree sees a change and the file still runs
  case "$1" in
    *.dart) echo "// edit" >> "$repo/$1" ;;
    *) echo "# edit" >> "$repo/$1" ;;
  esac
}
