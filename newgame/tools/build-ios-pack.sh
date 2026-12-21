#!/usr/bin/env bash
# Speed test trial: exports newgame/ as the pack the iPhone app carries, in place of the 3D map's file at
# controller_app/ios/GodotMap/Runner.pck (git restores that one). Builds no app and calls no other tool.
#
# Usage: newgame/tools/build-ios-pack.sh
# GODOT is the Godot console program (required).
set -euo pipefail

fail() { echo "FAIL ios pack: $1"; exit 1; }
win_path() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }

[ $# = 0 ] || { echo "usage: build-ios-pack.sh" >&2; exit 2; }
repo="$(cd "$(dirname "$0")/../.." && pwd)"
out="$repo/newgame/build/ios"
target="$repo/controller_app/ios/GodotMap/Runner.pck"
[ -n "${GODOT:-}" ] && [ -f "$GODOT" ] || fail "GODOT must name the Godot console program"

mkdir -p "$out"
# Godot must not import the build outputs as project files.
: >"$repo/newgame/build/.gdignore"
pack="$out/Runner.pck"
rm -f "$pack"
timeout 120 "$GODOT" --headless --path "$(win_path "$repo/newgame")" --log-file "$(win_path "$out/import.log")" --import \
  || fail "import failed (log $out/import.log)"
timeout 120 "$GODOT" --headless --path "$(win_path "$repo/newgame")" --log-file "$(win_path "$out/export.log")" \
  --export-pack iOS "$(win_path "$pack")" || fail "export failed (log $out/export.log)"
[ -s "$pack" ] || fail "no pack written (log $out/export.log)"
if grep -a -q 'tests/test_' "$pack"; then fail "the pack holds tests"; fi

cp "$pack" "$target"
echo "pack: $target"
echo "size: $(wc -c <"$target" | tr -d ' ') bytes"
echo "sha256: $(sha256sum "$target" | cut -d' ' -f1)"
