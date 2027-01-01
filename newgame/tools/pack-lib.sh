# The export of newgame/ as a pack, shared by build-ios-pack.sh and build-android.sh: sourced by them, never run on its
# own. The two steps are apart because the iPhone script takes the sources' hashes between them.
# Uses its caller's fail (says why and exits), repo, GODOT (the Godot console program) and out (the folder for the
# logs); its caller has set -e.

win_path() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }

# godot_run <log name> <arguments>...
godot_run() {
  local log="$out/$1"
  shift
  timeout 120 "$GODOT" --headless --path "$(win_path "$repo/newgame")" --log-file "$(win_path "$log")" "$@"
}

import_project() {
  [ -n "${GODOT:-}" ] && [ -f "$GODOT" ] || fail "GODOT must name the Godot console program"
  mkdir -p "$out"
  # Godot must not import the build outputs as project files.
  : >"$repo/newgame/build/.gdignore"
  godot_run import.log --import || fail "import failed (log $out/import.log)"
}

# export_pack <preset of export_presets.cfg> <pack>: writes the pack anew; fails when there is none or it holds tests.
export_pack() {
  rm -f "$2"
  godot_run export.log --export-pack "$1" "$(win_path "$2")" || fail "export failed (log $out/export.log)"
  [ -s "$2" ] || fail "no pack written (log $out/export.log)"
  if grep -a -q 'tests/test_' "$2"; then fail "the pack holds tests"; fi
}
