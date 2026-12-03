#!/usr/bin/env bash
# m17 rec1 c1: commits exactly the named paths under docs/briefs/m17/<batch>/ as one record commit.
# The message and identity are fixed (m17 <batch>: batch records, devtestman187); no -A, no -f, no --no-verify.
# Limit it cannot enforce: `bash tools/commit-record.sh` also gives $0 = tools/commit-record.sh, so the allow
# rule's prefix and the kit guard must refuse the bash form.
#
#   tools/commit-record.sh docs/briefs/m17/<batch>/<path> [more paths]    (from the repo root)
#
# A refusal prints to stderr and exits 2 without committing.
set -u
refuse() { echo "commit-record: $1" >&2; exit 2; }
[ "$0" = tools/commit-record.sh ] || refuse "run it as tools/commit-record.sh from the repo root"
top="$(git rev-parse --show-toplevel 2>/dev/null)" || refuse "not inside a git repository"
[ -n "$top" ] || refuse "not inside a git repository"
[ "$(pwd -P)" = "$(cd "$top" && pwd -P)" ] || refuse "run it from the repo root, not from a subfolder"
for v in GIT_INDEX_FILE GIT_DIR GIT_WORK_TREE; do
  [ -z "${!v+x}" ] || refuse "$v is set; unset it and run again"
done
[ $# -ge 1 ] || refuse "give at least one path under docs/briefs/m17/<batch>/"
# The batch folder name, and the one run.log that may be committed though git ignores it (directly in the batch).
batch_re='^docs/briefs/m17/([A-Za-z0-9][A-Za-z0-9._-]*)/[A-Za-z0-9._/-]+$'
run_log_re='^docs/briefs/m17/[^/]+/run\.log$'
# check_path <path>: refuses a symlink, a folder, a missing path that is not a tracked file, an ignored file (other
# than the run.log above), and an unchanged file. Nothing is staged yet, so a refusal here commits nothing.
check_path() {
  local p="$1" parts seg prefix=""
  IFS=/ read -r -a parts <<< "$p"
  for seg in "${parts[@]}"; do
    prefix="${prefix:+$prefix/}$seg"
    [ -L "$prefix" ] && refuse "$p: a symlink is not allowed ($prefix)"
  done
  [ -d "$p" ] && refuse "$p: is a folder; give the files in it"
  if [ ! -f "$p" ]; then
    [ -n "$(git ls-files -- "$p")" ] || refuse "$p: does not exist and is not a tracked file"
    plain+=("$p")
    return 0
  fi
  if git check-ignore -q -- "$p"; then
    [[ "$p" =~ $run_log_re ]] && { forced+=("$p"); return 0; }
    refuse "$p: ignored by .gitignore; not committed"
  fi
  [ -n "$(git status --porcelain --ignored -- "$p")" ] || refuse "$p: unchanged; nothing to commit"
  plain+=("$p")
}
batch="" plain=() forced=()
for p in "$@"; do
  case "$p" in
    /*|[A-Za-z]:*) refuse "$p: an absolute path or a drive is not allowed" ;;
    *\\*) refuse "$p: a backslash is not allowed; use /" ;;
    -*) refuse "$p: a leading dash is not allowed" ;;
    *\**|*\?*|*\[*|*\]*|*:*) refuse "$p: a glob character or a colon is not allowed" ;;
  esac
  case "/$p/" in */./*|*/../*|*//*) refuse "$p: a . or .. segment, or an empty one, is not allowed" ;; esac
  if [[ "$p" =~ $batch_re ]]; then
    this="${BASH_REMATCH[1]}"
    [ -z "$batch" ] || [ "$batch" = "$this" ] || refuse "$p: one batch per call; this call already has $batch"
    batch="$this"
  elif [ "$p" != docs/briefs/m17/STATUS.md ] && [ "$p" != docs/flash-lessons.md ] \
    && [ "$p" != docs/code-health.md ]; then
    refuse "$p: outside the set; give docs/briefs/m17/<batch>/<file> or one of the three named files"
  fi
  check_path "$p"
done
[ -n "$batch" ] || refuse "give at least one path under docs/briefs/m17/<batch>/"
if ! git diff --cached --quiet; then
  echo "commit-record: refused, these paths are already staged:" >&2
  git diff --cached --name-only >&2
  exit 2
fi
unset GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
if [ "${#plain[@]}" -gt 0 ]; then
  git add -- "${plain[@]}" || { git reset -q; refuse "git add failed; nothing committed"; }
fi
if [ "${#forced[@]}" -gt 0 ]; then
  git add -f -- "${forced[@]}" || { git reset -q; refuse "git add failed; nothing committed"; }
fi
want="$(printf '%s\n' "$@" | sort)"
got="$(git diff --cached --name-only | sort)"
if [ "$got" != "$want" ]; then
  echo "commit-record: refused, the staged paths differ from the arguments:" >&2
  printf '%s\n' "$got" >&2
  git reset -q
  exit 2
fi
if ! git -c user.name=devtestman187 \
  -c user.email=347253452+devtestman187@users.noreply.github.com \
  commit -q -m "m17 $batch: batch records"; then
  git reset -q
  refuse "commit failed (a hook?); nothing committed, paths unstaged"
fi
git rev-parse HEAD
