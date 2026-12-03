#!/usr/bin/env bash
# m17 rec1 c2: tests the path rules of tools/commit-record.sh on throw-away git repos, in the c1 harness style.
# Every refused path exits 2 with one line that names its rule and leaves HEAD and the index as they were; an
# accepted path set is committed exactly; a run.log directly in a batch folder is committed though git ignores it.
#
#   bash tools/tests/commit-record-paths-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/commit-record-paths-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0 cases=0 r="" out="" code=0 before="" index_before=""
SCRIPT=tools/commit-record.sh
ID_LINE="devtestman187 <347253452+devtestman187@users.noreply.github.com>"
git_t() { git -c user.name=gate-test -c user.email=gate-test@example.invalid "$@"; }
# put <path> <text>: writes a file in the current test repo, one trailing newline added.
put() { mkdir -p "$r/$(dirname "$1")" && printf '%s\n' "$2" > "$r/$1"; }
# new_repo <name>: a repo whose base commit holds notes.txt, a .gitignore with *.log (as the real repo has) and the
# script. The repo's own user.* differ from the record identity on purpose.
new_repo() {
  r="$tmp/$1"
  git init -q "$r" || exit 2
  git -C "$r" config user.name other-person || exit 2
  git -C "$r" config user.email other@example.invalid || exit 2
  put notes.txt "notes" || exit 2
  put .gitignore "*.log" || exit 2
  mkdir -p "$r/tools" && cp "$SCRIPT" "$r/tools/" && chmod +x "$r/tools/commit-record.sh" || exit 2
  git -C "$r" add notes.txt .gitignore tools/commit-record.sh || exit 2
  git_t -C "$r" commit -q -m base || exit 2
}
# head_sha: the test repo's HEAD.
head_sha() { git -C "$r" rev-parse HEAD; }
# mark: remembers HEAD and the index, to compare after the next run.
mark() { before=$(head_sha); index_before=$(git -C "$r" ls-files -s); }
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
# refusal <name> <text>: the last run must exit 2 with one line naming text, with HEAD and the index as mark saw them.
refusal() {
  local lines ok=0
  lines=$(printf '%s\n' "$out" | wc -l)
  if [ "$code" = 2 ] && [ "$lines" -eq 1 ] && [ "$(head_sha)" = "$before" ] \
    && [ "$(git -C "$r" ls-files -s)" = "$index_before" ] && [ -z "$(git -C "$r" diff --cached --name-only)" ] \
    && printf '%s\n' "$out" | grep -qF -- "$2"; then ok=1; fi
  check "$1" $ok
}
# refuse_run <name> <text> <command...>: mark, run the command in the test repo, then check the refusal.
refuse_run() {
  local name="$1" text="$2"
  shift 2
  mark
  run_in "$r" "$@"
  refusal "$name" "$text"
}
# accept_run <name> <paths...>: runs the script on the paths; the run must exit 0 and add one commit on the old HEAD
# that holds exactly those paths.
accept_run() {
  local name="$1"
  shift
  mark
  run_in "$r" tools/commit-record.sh "$@"
  check "$name: exits 0" "$(same "$code" 0)"
  check "$name: one new commit on the old HEAD" "$(same "$(git -C "$r" rev-parse HEAD^)" "$before")"
  check "$name: the commit holds exactly those paths" \
    "$(same "$(git -C "$r" diff-tree --no-commit-id --name-only -r HEAD | sort)" "$(printf '%s\n' "$@" | sort)")"
}

# Refusals: one repo that is never committed to, so every case sees the same HEAD and index.
new_repo refuse
put docs/briefs/m17/b1/t.md "tracked, unchanged"
put docs/briefs/m17/b1/run.log "tracked run log"
git_t -C "$r" add docs/briefs/m17/b1/t.md || exit 2
git_t -C "$r" add -f docs/briefs/m17/b1/run.log || exit 2
git_t -C "$r" commit -q -m tracked || exit 2
put docs/briefs/m17/b1/x.md "brief text"
put docs/briefs/m17/b2/y.md "brief text"
put docs/briefs/m17/other.md "outside the set"
put tools/x.sh "outside the set"
put docs/driver-kit.md "outside the set"
put .claude/settings.json "outside the set"
put docs/briefs/m17/b1/flash-x.log "ignored log"
put docs/briefs/m17/b1/sub/z.md "inside a subfolder"
put docs/briefs/m17/b1/sub/run.log "ignored log in a subfolder"
refuse_run "no argument is refused" "at least one path" tools/commit-record.sh
refuse_run "an absolute path is refused" "absolute path" tools/commit-record.sh '/x'
refuse_run "a drive path C:/x is refused" "absolute path" tools/commit-record.sh 'C:/x'
refuse_run "a drive path C:\\x is refused" "absolute path" tools/commit-record.sh 'C:\x'
refuse_run "a backslash is refused" "backslash" tools/commit-record.sh 'docs/briefs/m17/b1\x.md'
refuse_run "a .. segment is refused" "segment" tools/commit-record.sh 'docs/briefs/m17/b1/../b2/y.md'
refuse_run "a . segment is refused" "segment" tools/commit-record.sh 'docs/briefs/m17/b1/./x.md'
refuse_run "an empty segment is refused" "segment" tools/commit-record.sh 'docs/briefs/m17/b1//x.md'
refuse_run "a * is refused" "glob character" tools/commit-record.sh 'docs/briefs/m17/b1/a*.md'
refuse_run "a ? is refused" "glob character" tools/commit-record.sh 'docs/briefs/m17/b1/a?.md'
refuse_run "a [ is refused" "glob character" tools/commit-record.sh 'docs/briefs/m17/b1/a[1].md'
refuse_run "a ] is refused" "glob character" tools/commit-record.sh 'docs/briefs/m17/b1/a]1.md'
refuse_run "a : is refused" "glob character" tools/commit-record.sh 'docs/briefs/m17/b1/a:b.md'
refuse_run "a leading dash is refused" "leading dash" tools/commit-record.sh '-x.md'
refuse_run "docs/briefs/m17/other.md is outside the set" "outside the set" tools/commit-record.sh docs/briefs/m17/other.md
refuse_run "tools/x.sh is outside the set" "outside the set" tools/commit-record.sh tools/x.sh
refuse_run "docs/driver-kit.md is outside the set" "outside the set" tools/commit-record.sh docs/driver-kit.md
refuse_run ".claude/settings.json is outside the set" "outside the set" tools/commit-record.sh .claude/settings.json
refuse_run "a second batch folder is refused" "one batch" \
  tools/commit-record.sh docs/briefs/m17/b1/x.md docs/briefs/m17/b2/y.md
refuse_run "a folder as argument is refused" "folder" tools/commit-record.sh docs/briefs/m17/b1/sub
refuse_run "a missing path is refused" "does not exist" tools/commit-record.sh docs/briefs/m17/b1/nothere.md
refuse_run "an unchanged tracked file is refused" "unchanged" tools/commit-record.sh docs/briefs/m17/b1/t.md
refuse_run "an unchanged tracked run.log is refused" "unchanged" tools/commit-record.sh docs/briefs/m17/b1/run.log
refuse_run "an ignored untracked file is refused" "ignored" tools/commit-record.sh docs/briefs/m17/b1/flash-x.log
refuse_run "an ignored run.log in a subfolder is refused" "ignored" \
  tools/commit-record.sh docs/briefs/m17/b1/sub/run.log
refuse_run "one good and one bad path: nothing committed" "outside the set" \
  tools/commit-record.sh docs/briefs/m17/b1/x.md docs/briefs/m17/other.md

# Symlinks: made only when ln -s makes real links here; otherwise the cases are skipped with a note.
if ln -s "$r/notes.txt" "$r/docs/briefs/m17/b1/link.md" 2>/dev/null \
  && ln -s b1 "$r/docs/briefs/m17/lnk" 2>/dev/null && [ -L "$r/docs/briefs/m17/b1/link.md" ] \
  && [ -L "$r/docs/briefs/m17/lnk" ]; then
  refuse_run "a symlink as the path is refused" "symlink" tools/commit-record.sh docs/briefs/m17/b1/link.md
  refuse_run "a symlink as a parent below m17 is refused" "symlink" tools/commit-record.sh docs/briefs/m17/lnk/x.md
else
  echo "note: the two symlink cases are skipped, ln -s made no symlink here"
fi

# Refused: docs/code-health.md alone has no batch path, so there is nothing to record (commit-record.sh:64).
new_repo healthalone
put docs/code-health.md "health"
refuse_run "docs/code-health.md alone is refused" "at least one path under" tools/commit-record.sh docs/code-health.md

# Accepted: a batch file with docs/code-health.md riding along.
new_repo ride
put docs/briefs/m17/b1/x.md "brief text"
put docs/code-health.md "health"
accept_run "a batch file with docs/code-health.md riding along" docs/briefs/m17/b1/x.md docs/code-health.md

# Accepted: a tracked batch file that is now deleted. A preserved-behaviour guard: the c1 core accepted it too, so
# this case keeps that behaviour rather than testing a new rule; the refusal after it is the new rule.
new_repo deleted
put docs/briefs/m17/b1/gone.md "to delete"
git_t -C "$r" add docs/briefs/m17/b1/gone.md || exit 2
git_t -C "$r" commit -q -m "add gone" || exit 2
rm "$r/docs/briefs/m17/b1/gone.md"
accept_run "a tracked deleted batch file" docs/briefs/m17/b1/gone.md
refuse_run "a never-tracked missing batch file is refused" "does not exist and is not a tracked file" \
  tools/commit-record.sh docs/briefs/m17/b1/never.md

# Accepted: an untracked run.log directly in the batch folder, which .gitignore ignores.
new_repo runlog
put docs/briefs/m17/b1/run.log "run log"
if git -C "$r" check-ignore -q -- docs/briefs/m17/b1/run.log; then
  check "the run.log is ignored by .gitignore" 1
else
  check "the run.log is ignored by .gitignore" 0
fi
accept_run "an untracked ignored run.log in the batch folder" docs/briefs/m17/b1/run.log

echo "$((cases - fails)) of $cases cases PASS"
[ "$fails" = 0 ]
