#!/usr/bin/env bash
# Speed test trial: exports newgame/ as the pack the iPhone app carries, in place of the 3D map's file at
# controller_app/ios/GodotMap/Runner.pck (git restores that one). Builds no app and calls no other tool.
# The pack is committed, so it goes stale when newgame/ changes: each export also writes ios-pack-sources.txt
# (the pack's sha256, then the git hash and path of every exported source), and --check compares the two.
#
# Usage: newgame/tools/build-ios-pack.sh                  export; GODOT is the Godot console program (required)
#        newgame/tools/build-ios-pack.sh --check [repo]   read only, no Godot: exit 1 and name files if stale, or
#                                                         if a file Godot would pack is not in git
set -euo pipefail

fail() { echo "FAIL ios pack: $1"; exit 1; }
win_path() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }
# Read from stdin: given a Windows path, sha256sum puts a backslash in front of the hash.
sha_of() { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi <"$1" | cut -d' ' -f1; }

pack_in_repo=controller_app/ios/GodotMap/Runner.pck
list_in_repo=newgame/tools/ios-pack-sources.txt

# Keeps the paths the iOS preset exports. Left out: what the preset excludes (tests/, tools/) and what Godot never
# packs (.md, .uid, dot files and folders). docs/ is not left out: a .json, .gd or picture there is packed.
exported() { { grep -v -E '^(tests|tools)/|\.(md|uid)$|(^|/)\.' || true; }; }

# The tracked files under newgame/ that the iOS preset exports, plus the two that steer the export.
source_files() {
  git -C "$1/newgame" -c core.quotePath=false ls-files | exported |
    while IFS= read -r f; do if [ -f "$1/newgame/$f" ]; then printf '%s\n' "$f"; fi; done
}

# The files Godot would pack that git does not have, ignored ones included. build/ holds a .gdignore, so Godot
# never reads it. A .txt is packed only through the preset's include filter.
untracked_files() {
  git -C "$1/newgame" -c core.quotePath=false ls-files -o | exported |
    { grep -v -E '^build/|\.txt$' || true; }
}

# "<git hash> <path>" per source. hash-object applies the repository's filters, so line endings don't matter.
source_lines() {
  local files
  files="$(source_files "$1")"
  # To stderr: callers take the lines through $(...), which would swallow the reason.
  [ -n "$files" ] || fail "no source files under newgame/" >&2
  paste -d' ' <(printf '%s\n' "$files" | sed 's|^|newgame/|' | git -C "$1" hash-object --stdin-paths) \
    <(printf '%s\n' "$files")
}

# The file names in a Godot pack's directory (formats 2 and up), one per line.
pack_names() {
  perl -e '
    open my $f, "<:raw", $ARGV[0] or exit 1;
    local $/;
    my $d = <$f>;
    exit 1 unless length $d >= 40 && substr($d, 0, 4) eq "GDPC";
    my $v = unpack "V", substr($d, 4, 4);
    my $at = $v >= 3 ? unpack("Q<", substr($d, 32, 8)) : 96;
    my $count = unpack "V", substr($d, $at, 4);
    $at += 4;
    for (1 .. $count) {
      exit 1 if $at + 4 > length $d;
      my $len = unpack "V", substr($d, $at, 4);
      my $name = substr($d, $at + 4, $len);
      $name =~ s/\0+\z//;
      $name =~ s{^res://}{};
      print "$name\n";
      $at += 4 + $len + 36;
    }
  ' "$1"
}

check() {
  local root="$1" pack="$1/$pack_in_repo" list="$1/$list_in_repo" names now problems
  names="$(pack_names "$pack")" || fail "the pack cannot be read"
  now="$(source_lines "$root")"
  # A script or scene is packed as <name>.remap, an imported file as <name>.import.
  problems="$(awk '
    NR == FNR { in_pack[$0] = 1; next }
    {
      path = substr($0, index($0, " ") + 1)
      want = path == "project.godot" ? "project.binary" : path
      if (path != "export_presets.cfg" && !(want in in_pack) && !((want ".remap") in in_pack) &&
          !((want ".import") in in_pack))
        print "FAIL ios pack: missing from the pack: " path
    }' <(printf '%s\n' "$names") <(printf '%s\n' "$now"))"
  if [ ! -f "$list" ]; then
    problems+=$'\n'"FAIL ios pack: no list file $list_in_repo"
  else
    problems+=$'\n'"$(awk -v pack="$(sha_of "$pack")" '
      { sub(/\r$/, "") }
      NR == FNR && $1 == "pack" { listed_pack = $2; next }
      { i = index($0, " "); hash = substr($0, 1, i - 1); path = substr($0, i + 1) }
      NR == FNR { was[path] = hash; order[++n] = path; next }
      {
        seen[path] = 1
        if (!(path in was)) later[++m] = "added since the pack was made: " path
        else if (was[path] != hash) later[++m] = "changed since the pack was made: " path
      }
      END {
        if (listed_pack != pack) print "FAIL ios pack: the pack is not the one the list was made for"
        for (j = 1; j <= m; j++) print "FAIL ios pack: " later[j]
        for (j = 1; j <= n; j++)
          if (!(order[j] in seen)) print "FAIL ios pack: removed since the pack was made: " order[j]
      }' "$list" <(printf '%s\n' "$now"))"
  fi
  problems+=$'\n'"$(untracked_files "$root" | sed 's|^|FAIL ios pack: not in git, but would be packed: |')"
  problems="$(printf '%s\n' "$problems" | sed '/^$/d')"
  if [ -n "$problems" ]; then
    printf '%s\n' "$problems"
    exit 1
  fi
  echo "ok ios pack: $(printf '%s\n' "$now" | wc -l | tr -d ' ') source files match"
}

repo="$(cd "$(dirname "$0")/../.." && pwd)"
if [ "${1:-}" = --check ] && [ $# -le 2 ]; then
  check "${2:-$repo}"
  exit 0
fi
[ $# = 0 ] || { echo "usage: build-ios-pack.sh [--check [repo]]" >&2; exit 2; }
out="$repo/newgame/build/ios"
target="$repo/$pack_in_repo"
[ -n "${GODOT:-}" ] && [ -f "$GODOT" ] || fail "GODOT must name the Godot console program"

mkdir -p "$out"
# Godot must not import the build outputs as project files.
: >"$repo/newgame/build/.gdignore"
pack="$out/Runner.pck"
rm -f "$pack"
timeout 120 "$GODOT" --headless --path "$(win_path "$repo/newgame")" --log-file "$(win_path "$out/import.log")" --import \
  || fail "import failed (log $out/import.log)"
# Taken after the import, which may rewrite .import files, and again after the export: the list must name exactly
# what went into the pack.
before="$(source_lines "$repo")"
timeout 120 "$GODOT" --headless --path "$(win_path "$repo/newgame")" --log-file "$(win_path "$out/export.log")" \
  --export-pack iOS "$(win_path "$pack")" || fail "export failed (log $out/export.log)"
[ -s "$pack" ] || fail "no pack written (log $out/export.log)"
if grep -a -q 'tests/test_' "$pack"; then fail "the pack holds tests"; fi

sources="$(source_lines "$repo")"
if [ "$sources" != "$before" ]; then
  # The lines only one of the two has, as paths.
  moved="$(printf '%s\n%s\n' "$before" "$sources" | sort | uniq -u | cut -d' ' -f2- | sort -u | tr '\n' ' ')"
  fail "the sources changed during the export: ${moved% }"
fi
cp "$pack" "$target"
printf 'pack %s\n%s\n' "$(sha_of "$target")" "$sources" >"$repo/$list_in_repo"
echo "pack: $target"
echo "size: $(wc -c <"$target" | tr -d ' ') bytes"
echo "sha256: $(sha_of "$target")"
