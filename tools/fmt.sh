#!/usr/bin/env bash
# Runs dart format only on paths inside the git worktree (tools6 k3), so a job cannot reformat files outside its
# worktree through the format tool. Every argument is checked before anything is formatted; one bad argument refuses
# the whole call.
#
#   tools/fmt.sh <path>...
#
# A refusal writes one line `fmt.sh: refused '<arg>': <why>` to stderr and exits 2. Otherwise the exit code of
# dart format is passed through. Tested by tools/tests/fmt-test.sh.
set -u

refuse() { # refuse <arg> <why>: one stderr line, then exit 2
  echo "fmt.sh: refused '$1': $2" >&2
  exit 2
}

check_arg() { # check_arg <path>: returns only if the path is an existing file or folder inside the worktree
  local arg=$1 dir real
  case $arg in
    "") refuse "" "empty argument" ;;
    -*) refuse "$arg" "starts with a dash" ;;
    /*) refuse "$arg" "starts with a slash" ;;
    '\'*) refuse "$arg" "starts with a backslash" ;;
    '~'*) refuse "$arg" "starts with a tilde" ;;
    [A-Za-z]:*) refuse "$arg" "has a drive letter" ;;
    *'\'*) refuse "$arg" "holds a backslash" ;;
    ..|../*|*/..|*/../*) refuse "$arg" "has a .. segment" ;;
  esac
  [ -e "$arg" ] || refuse "$arg" "does not exist"
  [ -L "$arg" ] && refuse "$arg" "is a symlink"
  if [ -d "$arg" ]; then dir=$arg; else dir=$(dirname -- "$arg"); fi
  real=$(cd -P -- "$dir" && pwd -P) || refuse "$arg" "its folder cannot be resolved"
  case $real in
    "$root" | "$root"/*) ;;
    *) refuse "$arg" "resolves outside the worktree" ;;
  esac
}

[ $# -gt 0 ] || {
  echo "fmt.sh: refused: no path given" >&2
  exit 2
}
top=$(git rev-parse --show-toplevel 2>/dev/null) || {
  echo "fmt.sh: refused: not inside a git worktree" >&2
  exit 2
}
root=$(cd -P -- "$top" && pwd -P) || exit 2
for arg in "$@"; do
  check_arg "$arg"
done
dart format "$@"
