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
case "$1" in
  docs/briefs/m17/?*/?*) ;;
  *) refuse "the first path must be under docs/briefs/m17/<batch>/" ;;
esac
batch="${1#docs/briefs/m17/}"
batch="${batch%%/*}"
if ! git diff --cached --quiet; then
  echo "commit-record: refused, these paths are already staged:" >&2
  git diff --cached --name-only >&2
  exit 2
fi
unset GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
git add -- "$@" || { git reset -q; refuse "git add failed; nothing committed"; }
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
