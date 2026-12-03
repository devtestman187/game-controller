#!/usr/bin/env bash
# m17 rec1 c1: tests tools/commit-record.sh on throw-away git repos (a base commit pushed to a bare origin, then one
# record commit). The record holds exactly the named batch paths, is authored as devtestman187 and never pushes;
# every refused call form exits 2 with one line and leaves HEAD and the index as they were.
#
#   bash tools/tests/commit-record-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/commit-record-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0 cases=0 r="" o="" out="" code=0 before=""
SCRIPT=tools/commit-record.sh
ID_LINE="devtestman187 <347253452+devtestman187@users.noreply.github.com>"
git_t() { git -c user.name=gate-test -c user.email=gate-test@example.invalid "$@"; }
# put <path> <text>: writes a file in the current test repo, one trailing newline added.
put() { mkdir -p "$r/$(dirname "$1")" && printf '%s\n' "$2" > "$r/$1"; }
# new_repo <name>: a repo with a bare origin; its base commit holds notes.txt and the script (when it exists) and is
# pushed to origin. The repo's own user.* differ from the record identity on purpose.
new_repo() {
  r="$tmp/$1" o="$tmp/$1-origin.git"
  git init -q "$r" || exit 2
  git init -q --bare "$o" || exit 2
  git -C "$r" remote add origin "$o" || exit 2
  git -C "$r" config user.name other-person || exit 2
  git -C "$r" config user.email other@example.invalid || exit 2
  put notes.txt "notes" || exit 2
  git -C "$r" add notes.txt || exit 2
  if [ -f "$SCRIPT" ]; then
    mkdir -p "$r/tools" && cp "$SCRIPT" "$r/tools/" && chmod +x "$r/tools/commit-record.sh" || exit 2
    git -C "$r" add tools/commit-record.sh || exit 2
  fi
  git_t -C "$r" commit -q -m base || exit 2
  git -C "$r" push -q origin HEAD:refs/heads/main || exit 2
}
# head_sha: the test repo's HEAD.
head_sha() { git -C "$r" rev-parse HEAD; }
# origin_refs: the bare origin's refs, to show a run never pushed.
origin_refs() { git -C "$o" for-each-ref --format='%(refname) %(objectname)'; }
# run_in <dir> <command...>: runs the command from dir and keeps its output (stderr too) and exit code.
run_in() { local dir="$1"; shift; out=$(cd "$dir" && "$@" 2>&1); code=$?; }
# same <got> <want>: 1 when the two strings are equal, else 0.
same() { if [ "$1" = "$2" ]; then echo 1; else echo 0; fi; }
# check <name> <ok: 1 or 0>: prints PASS or FAIL for one case; a FAIL also prints the last run's output.
check() {
  cases=$((cases + 1))
  if [ "$2" = 1 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    printf '%s\n' "$out" | sed 's/^/    | /'
    fails=$((fails + 1))
  fi
}
# refusal <name> [text]: the last run must exit 2 with one line (naming text when given) and leave HEAD as before.
refusal() {
  local lines ok=0
  lines=$(printf '%s\n' "$out" | wc -l)
  if [ "$code" = 2 ] && [ "$lines" -eq 1 ] && [ "$(head_sha)" = "$before" ]; then ok=1; fi
  if [ -n "${2:-}" ] && ! printf '%s\n' "$out" | grep -qF -- "$2"; then ok=0; fi
  check "$1" $ok
}

# Happy path: one changed file under the batch folder becomes one commit, run exactly as the allow rule names it.
new_repo happy
put docs/briefs/m17/b1/x.md "brief text"
before=$(head_sha)
origin_before=$(origin_refs)
run_in "$r" tools/commit-record.sh docs/briefs/m17/b1/x.md
echo "fact: $(git -C "$r" ls-files -s tools/commit-record.sh)"
check "happy path exits 0" "$(same "$code" 0)"
check "HEAD is one new commit on the old HEAD" "$(same "$(git -C "$r" rev-parse HEAD^)" "$before")"
check "the commit holds exactly docs/briefs/m17/b1/x.md" \
  "$(same "$(git -C "$r" diff-tree --no-commit-id --name-only -r HEAD)" docs/briefs/m17/b1/x.md)"
check "last stdout line is the new HEAD sha" "$(same "$(printf '%s\n' "$out" | tail -n 1)" "$(head_sha)")"
check "author and committer are the record identity" \
  "$(same "$(git -C "$r" log -1 --format='%an <%ae>|%cn <%ce>' HEAD)" "$ID_LINE|$ID_LINE")"
check "message is exactly m17 b1: batch records" "$(same "$(git -C "$r" log -1 --format=%s HEAD)" "m17 b1: batch records")"
ok=0
if [ -f "$SCRIPT" ] && [ "$(origin_refs)" = "$origin_before" ]; then ok=1; fi
check "origin refs unchanged after a run" $ok
ok=0
if [ -f "$SCRIPT" ] && ! grep -v '^[[:space:]]*#' "$SCRIPT" | grep -q push; then ok=1; fi
check "no non-comment line of the script contains push" $ok

# An unrelated modified file stays modified and out of the commit.
new_repo dirty
put notes.txt "changed"
put docs/briefs/m17/b1/x.md "brief text"
run_in "$r" tools/commit-record.sh docs/briefs/m17/b1/x.md
check "unrelated modified file stays modified and uncommitted" "$(same "$(git -C "$r" status --porcelain)" " M notes.txt")"

# A file staged beforehand: refused, no commit, index unchanged.
new_repo staged
put other.txt "other"
git -C "$r" add other.txt || exit 2
put docs/briefs/m17/b1/x.md "brief text"
before=$(head_sha)
index_before=$(git -C "$r" ls-files -s)
run_in "$r" tools/commit-record.sh docs/briefs/m17/b1/x.md
ok=0
if [ "$code" != 0 ] && [ "$(head_sha)" = "$before" ] && [ "$(git -C "$r" ls-files -s)" = "$index_before" ] \
  && printf '%s\n' "$out" | grep -qF other.txt; then ok=1; fi
check "a file staged beforehand: refused, non-zero, no commit, index unchanged, staged list shown" $ok

# Call forms and bad arguments, all refused before any commit.
new_repo forms
put docs/briefs/m17/b1/x.md "brief text"
before=$(head_sha)
run_in "$r" ./tools/commit-record.sh docs/briefs/m17/b1/x.md
refusal "./tools/commit-record.sh is refused" "commit-record:"
run_in "$r" "$r/tools/commit-record.sh" docs/briefs/m17/b1/x.md
refusal "an absolute path is refused" "commit-record:"
run_in "$r" bash "$r/tools/commit-record.sh" docs/briefs/m17/b1/x.md
refusal "bash /abs/tools/commit-record.sh is refused" "commit-record:"
run_in "$r" tools/commit-record.sh
refusal "no argument is refused" "commit-record:"
run_in "$r" tools/commit-record.sh notes.txt
refusal "a path outside docs/briefs/m17/<batch>/ is refused" "commit-record:"

# A copy run as tools/commit-record.sh from a subfolder: the repo-root check refuses it.
new_repo subdir
put docs/briefs/m17/b1/x.md "brief text"
mkdir -p "$r/sub/tools" && cp "$SCRIPT" "$r/sub/tools/" && chmod +x "$r/sub/tools/commit-record.sh" 2>/dev/null
before=$(head_sha)
run_in "$r/sub" tools/commit-record.sh docs/briefs/m17/b1/x.md
refusal "a copy run as tools/commit-record.sh from sub/ is refused" "repo root"

# Git's own location variables: each is refused by name, before any commit.
new_repo envs
put docs/briefs/m17/b1/x.md "brief text"
before=$(head_sha)
run_in "$r" env GIT_INDEX_FILE="$r/.git/index2" tools/commit-record.sh docs/briefs/m17/b1/x.md
refusal "GIT_INDEX_FILE set is refused" GIT_INDEX_FILE
run_in "$r" env GIT_DIR="$r/.git" tools/commit-record.sh docs/briefs/m17/b1/x.md
refusal "GIT_DIR set is refused" GIT_DIR
run_in "$r" env GIT_WORK_TREE="$r" tools/commit-record.sh docs/briefs/m17/b1/x.md
refusal "GIT_WORK_TREE set is refused" GIT_WORK_TREE

echo "$((cases - fails)) of $cases cases PASS"
[ "$fails" = 0 ]
