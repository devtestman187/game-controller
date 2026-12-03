#!/usr/bin/env bash
# Copies this repo's fixed Thumb Party agents (.claude/agents/thumb-*.md) to the user-level agents
# folder (~/.claude/agents), so a session started outside the worktree (for example in the E-drive
# AI folder) finds them. The repo file is the source; run this after editing one. Each copy gets a
# comment line after its frontmatter naming its source. A session started outside a git repo reads
# agents only from ~/.claude/agents; a running session picked up new copies with no restart (Nov 23).
#
#   tools/sync-agents.sh [--dest <dir>] [--skills-src <dir>] [--skills-dest <dir>] [--check]
#
# Skills: each <skills-src>/<name>/ folder (default .claude/skills) is copied file by file to
# <skills-dest>/<name>/ (default: a skills folder next to the agents --dest, so ~/.claude/skills).
# Skill files are copied unchanged, with no copy note. A missing skills source is not an error.
#
# --check copies nothing and exits 1 when a copy is missing or differs from its source.
# Exit 0 done (or all in sync with --check), 1 out of sync (--check), 2 bad use.
set -u
cd "$(dirname "$0")/.." || exit 2
dest="${HOME}/.claude/agents"
skills_src=".claude/skills"
skills_dest=""
check=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dest) dest="${2:-}"; shift 2 || exit 2 ;;
    --skills-src) skills_src="${2:-}"; shift 2 || exit 2 ;;
    --skills-dest) skills_dest="${2:-}"; shift 2 || exit 2 ;;
    --check) check=1; shift ;;
    *) echo "usage: tools/sync-agents.sh [--dest <dir>] [--skills-src <dir>]" \
         "[--skills-dest <dir>] [--check]" >&2; exit 2 ;;
  esac
done
[ -n "$dest" ] || exit 2
[ -n "$skills_dest" ] || skills_dest="$(dirname "$dest")/skills"
src_label="$(basename "$(pwd)")"

render() { # render <source>: the source with the copy note after the closing frontmatter line
  awk -v note="<!-- User-level copy of ${src_label}/$1 (tools/sync-agents.sh). Thumb Party only: the worktree comes in the prompt. The repo file is the source; edit it and re-run the script. -->" '
    { print }
    /^---[[:space:]]*$/ { n++; if (n == 2) { print ""; print note } }
  ' "$1"
}

stale=0
mkdir -p "$dest" 2> /dev/null || [ "$check" = 1 ] || exit 2
for f in .claude/agents/thumb-*.md .claude/agents/fable-*.md; do
  [ -f "$f" ] || continue
  name="$(basename "$f")"
  if [ "$check" = 1 ]; then
    if ! render "$f" | cmp -s - "$dest/$name"; then echo "differs: $name"; stale=1; fi
  else
    render "$f" > "$dest/$name" && echo "copied: $name"
  fi
done
for d in "$skills_src"/*/; do
  [ -d "$d" ] || continue
  skill="$(basename "$d")"
  for f in "$d"*; do
    [ -f "$f" ] || continue
    file="$(basename "$f")"
    if [ "$check" = 1 ]; then
      if ! cmp -s "$f" "$skills_dest/$skill/$file"; then echo "differs: skills/$skill/$file"; stale=1; fi
    else
      mkdir -p "$skills_dest/$skill" || exit 2
      cp "$f" "$skills_dest/$skill/$file" && echo "copied: skills/$skill/$file"
    fi
  done
done
exit "$stale"
