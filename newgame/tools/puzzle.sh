#!/usr/bin/env bash
# The puzzle tool of the new game: make, check and draw one puzzle of newgame/data/shape.
#
#   newgame/tools/puzzle.sh new <id> --level easy|medium|hard [--name "Name"]
#   newgame/tools/puzzle.sh check [id]     # no id: the whole library
#   newgame/tools/puzzle.sh render <id>    # four pictures into newgame/build/render/
#
# GODOT is the Godot console program. PUZZLE_LIMIT_S is the overall time limit (default 60, as in puzzle.gd).
set -euo pipefail

if [ -z "${GODOT:-}" ] || [ ! -f "$GODOT" ]; then
  echo "GODOT must name the Godot console program (Godot 4.8)." >&2
  exit 2
fi

project="$(cd "$(dirname "$0")/.." && pwd)"
if command -v cygpath >/dev/null 2>&1; then project="$(cygpath -m "$project")"; fi

# Only render needs a window.
window=(--headless)
if [ "${1:-}" = render ]; then window=(); fi

exec timeout "${PUZZLE_LIMIT_S:-60}" "$GODOT" ${window[@]+"${window[@]}"} --no-header --path "$project" \
  --rendering-method gl_compatibility --script res://tools/puzzle.gd -- "$@"
