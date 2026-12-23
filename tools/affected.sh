#!/usr/bin/env bash
# Maps changed paths to the check.sh test suites they can affect, and prints a suite's package
# folders, so the runner can skip the suites a change cannot reach (CHECK_SKIP). The suite table
# comes from `check.sh --list`; the graph from the `path:` dependencies (dependencies,
# dev_dependencies and dependency_overrides) in each suite folder's pubspec.yaml, transitively.
#
#   bash tools/affected.sh [paths...]         suites for the paths (default: git status)
#   bash tools/affected.sh --not [paths...]   the other suites, one line, for CHECK_SKIP
#   bash tools/affected.sh --deps <suite>     folders of the suite's package and its dependencies
#   bash tools/affected.sh --deps-all         every suite's --deps folders in one pass
#   bash tools/affected.sh --script-reads <script>...   each tools test script's own folders, one line each
#
# Output: test suite names one per line in check.sh order (never format or analyze). --not prints
# the complement on one space-separated line (a blank line when every suite is selected). --deps
# prints one repo-relative folder per line (the tools suite: `tools`, then its outside reads). --deps-all prints one
# "<suite> <folder>" line per suite folder, suites in check.sh order, so check-cache.sh runs this script once.
#
# Mapping: a path under a suite folder selects that suite and every suite depending on it. A
# pubspec.yaml, pubspec.lock, analysis_options.yaml, .gitattributes, tools/check.sh or tools/affected.sh selects
# every suite. docs/ and top-level *.md select none. Any other path (assets/, root files) selects
# every suite, the safe default. With no paths, git status against HEAD gives the paths: renames
# count both ends, untracked files are listed one by one.
#
# Extra reads: extra_suite[k] reads folder extra_folder[k] beyond its path dependencies. Each row's reason:
#   look reads packages/party_host and packages/rally_game: the lighting lint
#     (packages/toy_look/test/lighting_lints_test.dart) reads the board packages' lib folders.
#   host reads assets/: city_audio_test.dart and sound_keys_test.dart read the sound files.
#   host reads docs/briefs/m17/m17prep: night_cards_fit_test.dart reads the night card brief.
#   phone reads docs/briefs/m17/m17prep: night_result_fit_test.dart reads the night result brief.
#   phone reads site: site_guide_test.dart reads the tester guide.
#   phone and tv read assets/: game_assets (assets/) is a path dependency of party_host and tv_test_app,
#     which are in host's, phone's and tv's closures, so those suites take assets/ changes.
#   phone and tv read packages/godot_host: the phone and TV apps take the Godot host gate and channel
#     (packages/godot_host) at build time, so a change there reaches them too.
#   puzzle reads tools/sim and tools/level_new.dart: fuse_skill_test imports tools/sim/bots.dart, and
#     puzzle_new_test and puzzle_start_table_test import tools/level_new.dart. Neither file imports other
#     tools files, so these two entries are the whole set.
#   newgame reads packages/puzzle_game/puzzles (test_shape_library.gd reads the library puzzles) and its own script
#     tools/newgame-tests.sh.
#   godot (packages/godot_host) reads newgame/scripts/pacer.gd and flags.gd (godot_host_ios_pacing_test.dart) and the
#     phone app's controller_app/ios/Runner and Runner.xcodeproj/project.pbxproj (godot_host_ios_wiring_test.dart).
# iospack (tools/tests/ios-pack-test.sh compares the committed iPhone pack with newgame/) has newgame/ as its folder
# and reads controller_app/ios/GodotMap, that test and .gitattributes. A change in the pack's folder does not select
# phone: no phone test reads it (that rule is in mark(); check-cache.sh leaves the folder out of phone's key).
# tools reads what tools/tests/outside-reads.txt lists per test script (git pathspecs): a change to a listed path
# selects tools too, besides what the rules above select. A script with no row, a * row or a missing table makes
# tools read the whole repo (--deps prints "."; every path selects it). runner reads tools/ only.
# An extra folder adds no dependency closure of its own: --deps and --deps-all list only that folder, and
# a change under it selects the suite itself only (a read, not a code dependency; the path's own package
# still selects its dependents). A change under assets/ therefore selects host, phone and tv.
#
# Exit codes: 0 ok; 2 bad input: an unknown option, an unknown suite, --deps combined with --not
# or paths, or check.sh --list or git status failing.
#
# Pure bash and git; reads only, writes nothing.
set -u

root="$(cd "$(dirname "$0")/.." && pwd)" || exit 2
cd "$root" || exit 2

table="$(bash tools/check.sh --list)" || {
  echo "affected: check.sh --list failed" >&2
  exit 2
}
names=()
folders=()
while read -r name dir _; do
  case "$name" in
    '' | format | analyze) continue ;;
  esac
  names+=("$name")
  # The tools suite runs from "." in the table; its folder is tools/.
  case "$name" in
    tools | runner) folders+=(tools) ;;
    newgame | iospack) folders+=(newgame) ;; # run from "." too
    *) folders+=("$dir") ;;
  esac
done <<< "$table"
n=${#names[@]}

# The extra reads (see the header): suite extra_suite[k] reads folder extra_folder[k].
extra_suite=(look look host host phone phone phone tv puzzle puzzle phone tv newgame newgame iospack iospack iospack godot godot godot godot)
extra_folder=(packages/party_host packages/rally_game assets docs/briefs/m17/m17prep docs/briefs/m17/m17prep site assets assets tools/sim tools/level_new.dart packages/godot_host packages/godot_host packages/puzzle_game/puzzles tools/newgame-tests.sh
  controller_app/ios/GodotMap tools/tests/ios-pack-test.sh .gitattributes newgame/scripts/pacer.gd
  newgame/scripts/flags.gd controller_app/ios/Runner controller_app/ios/Runner.xcodeproj/project.pbxproj)

# extra_of <suite>: the extra read folders of that suite, one per line.
extra_of() {
  local k
  for ((k = 0; k < ${#extra_suite[@]}; k++)); do
    if [ "${extra_suite[k]}" = "$1" ]; then echo "${extra_folder[k]}"; fi
  done
  return 0
}

# extra_new <index>: the suite's extra folders that its dependency closure does not already list.
extra_new() {
  local t="$1" x i found
  while IFS= read -r x; do
    [ -n "$x" ] || continue
    found=0
    for ((i = 0; i < n; i++)); do
      case "${clos[t]}" in
        *" $i "*) if [ "${folders[i]}" = "$x" ]; then found=1; fi ;;
      esac
    done
    if [ "$found" = 0 ]; then echo "$x"; fi
  done < <(extra_of "${names[t]}")
  return 0
}

# norm <path>: resolves "." and ".." segments of a repo-relative path without touching the disk.
norm() {
  local -a parts=() out=()
  local part
  IFS=/ read -ra parts <<< "$1"
  for part in "${parts[@]}"; do
    case "$part" in
      '' | .) ;;
      ..) if [ "${#out[@]}" -gt 0 ]; then unset "out[${#out[@]}-1]"; fi ;;
      *) out+=("$part") ;;
    esac
  done
  local IFS=/
  echo "${out[*]}"
}

# direct[i]: " j ..." the suites that suite i's pubspec.yaml depends on by path. Only relative
# paths count, so the hosted `path:` package (path: ^1.9.1) is not a dependency.
declare -a direct=()
for ((i = 0; i < n; i++)); do
  direct[i]=""
  f="${folders[i]}"
  [ -f "$f/pubspec.yaml" ] || continue
  while IFS= read -r dep; do
    target="$(norm "$f/$dep")"
    for ((j = 0; j < n; j++)); do
      if [ "${folders[j]}" = "$target" ]; then direct[i]+=" $j"; fi
    done
  done < <(tr -d "\"'" < "$f/pubspec.yaml" | grep -E '^[[:space:]]+path:[[:space:]]*\.' |
    sed -E 's/^[[:space:]]+path:[[:space:]]*//; s/[[:space:]#].*$//')
done

# clos[i]: " j ..." every suite that suite i reaches through path dependencies, itself included.
# Cycles are allowed (game_kit and test_game depend on each other in dev_dependencies).
declare -a clos=()
for ((i = 0; i < n; i++)); do
  seen=" $i "
  grew=1
  while [ "$grew" = 1 ]; do
    grew=0
    for k in $seen; do
      for d in ${direct[k]}; do
        case "$seen" in
          *" $d "*) ;;
          *)
            seen+="$d "
            grew=1
            ;;
        esac
      done
    done
  done
  clos[i]="$seen"
done

# tool_rows_load: the one parser of tools/tests/outside-reads.txt. Sets tool_row[<script>] to the paths field of its
# rows. Fails when the table is missing.
tool_rows_load() {
  local table=tools/tests/outside-reads.txt name paths reason
  declare -gA tool_row=()
  [ -f "$table" ] || return 1
  while IFS='|' read -r name paths reason || [ -n "$name" ]; do
    name="${name//[[:space:]]/}"
    case "$name" in '' | \#*) continue ;; esac
    paths="${paths//$'\r'/}"
    [ -n "${paths//[[:space:]]/}" ] || paths='*'
    tool_row[$name]+=" $paths"
  done < "$table"
}

# script_reads <script>: sets reads to the outside paths of one script's row (none for -), or to "." when it has no
# row or a *, ! or empty one: the whole repo, the safe side.
reads=()
script_reads() {
  local p
  local -a list=()
  reads=(.)
  [ -n "${tool_row[$1]:-}" ] || return 0
  read -ra list <<< "${tool_row[$1]}"
  for p in "${list[@]}"; do
    case "$p" in '*' | '!') return 0 ;; esac
  done
  reads=()
  for p in "${list[@]}"; do
    [ "$p" = - ] || reads+=("$p")
  done
}

# tool_reads_load: sets tool_reads to the sorted outside paths of the tools suite's scripts (every
# tools/tests/*-test.sh outside runner-suite.txt, ios-pack-test.sh aside), or to "." when one of them reads the
# whole repo or the table is missing.
tool_reads=()
tool_reads_load() {
  local f s p all=""
  local -A runner=()
  tool_reads=(.)
  tool_rows_load || return 0
  if [ -f tools/tests/runner-suite.txt ]; then
    while read -r s || [ -n "$s" ]; do
      s="${s%$'\r'}"
      [ -n "$s" ] && runner[$s]=1
    done < tools/tests/runner-suite.txt
  fi
  for f in tools/tests/*-test.sh; do
    [ -f "$f" ] || continue
    s="${f##*/}"
    [ "$s" = ios-pack-test.sh ] || [ -n "${runner[$s]:-}" ] && continue
    script_reads "$s"
    for p in ${reads[@]+"${reads[@]}"}; do
      [ "$p" != . ] || return 0
      all+="$p"$'\n'
    done
  done
  tool_reads=()
  while IFS= read -r p; do [ -n "$p" ] && tool_reads+=("$p"); done < <(printf '%s' "$all" | LC_ALL=C sort -u)
  return 0
}

# suite_folders <index>: the suite's --deps folders, one per line. The tools suite: tools and its outside reads,
# or "." alone.
suite_folders() {
  local t="$1" i
  if [ "${names[t]}" = tools ]; then
    tool_reads_load
    if [ "${tool_reads[*]:-}" = . ]; then
      echo .
    else
      echo tools
      if [ "${#tool_reads[@]}" -gt 0 ]; then printf '%s\n' "${tool_reads[@]}"; fi
    fi
    return 0
  fi
  for ((i = 0; i < n; i++)); do
    case "${clos[t]}" in
      *" $i "*) echo "${folders[i]}" ;;
    esac
  done
  extra_new "$t"
}

# mark_tools <path>: selects the tools suite when the path is one of its outside reads (any path when it keys the
# whole repo). It adds to the other rules and never narrows what they select.
mark_tools() {
  local p="$1" x j
  for x in ${tool_reads[@]+"${tool_reads[@]}"}; do
    # $x unquoted on purpose: a * in a row matches as it does in a git pathspec.
    case "$p" in
      $x | $x/*) ;;
      *) [ "$x" = . ] || continue ;;
    esac
    for ((j = 0; j < n; j++)); do
      if [ "${names[j]}" = tools ]; then sel[j]=1; fi
    done
    return 0
  done
  return 0
}

declare -a sel=()
for ((i = 0; i < n; i++)); do sel[i]=0; done
every=0

# select_dependents <index>: selects the suite at the index and every suite that reaches it.
select_dependents() {
  local s
  for ((s = 0; s < n; s++)); do
    case "${clos[s]}" in
      *" $1 "*) sel[s]=1 ;;
    esac
  done
}

# mark <path>: selects the suites that a change to the path can affect.
mark() {
  local p="$1" i j
  case "$p" in
    pubspec.yaml | */pubspec.yaml | pubspec.lock | */pubspec.lock | analysis_options.yaml | */analysis_options.yaml | \
      .gitattributes) # line ends of every checkout; also an iospack read, which alone would select only that
      every=1
      return
      ;;
    tools/check.sh | tools/affected.sh)
      every=1
      return
      ;;
  esac
  local hit=0
  for ((i = 0; i < n; i++)); do
    # The committed iPhone pack: under controller_app/, but no phone test reads it (iospack's extra read).
    case "${names[i]} $p" in "phone controller_app/ios/GodotMap/"*) continue ;; esac
    case "$p" in
      "${folders[i]}" | "${folders[i]}"/*)
        select_dependents "$i"
        hit=1 # no early return: the tools and runner suites share the folder tools/
        ;;
    esac
  done
  for ((i = 0; i < ${#extra_suite[@]}; i++)); do
    case "$p" in
      "${extra_folder[i]}" | "${extra_folder[i]}"/*)
        for ((j = 0; j < n; j++)); do
          if [ "${names[j]}" = "${extra_suite[i]}" ]; then sel[j]=1; fi
        done
        hit=1
        ;;
    esac
  done
  [ "$hit" = 1 ] && return
  case "$p" in
    docs/*) return ;;
    */*) ;;
    *.md) return ;;
  esac
  every=1
}

# --script-reads <script>...: one "<script> <folder>..." line per tools test script, what its own key covers: tools
# and its row's paths, or "." (selftest-remember.sh), or "!" for a ! row (no key). A missing table gives "." for all.
if [ "${1:-}" = --script-reads ]; then
  shift
  tool_rows_load || tool_row=()
  for s in "$@"; do
    script_reads "$s"
    if [[ " ${tool_row[$s]:-} " == *[[:space:]]'!'[[:space:]]* ]]; then
      echo "$s !"
    elif [ "${reads[*]:-}" = . ]; then
      echo "$s ."
    else
      echo "$s tools${reads[*]:+ ${reads[*]}}"
    fi
  done
  exit 0
fi

deps_mode=0
deps_all=0
deps=""
not=0
paths=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --not) not=1 ;;
    --deps-all) deps_all=1 ;;
    --deps)
      if [ "$#" -lt 2 ]; then
        echo "affected: --deps needs a suite name" >&2
        exit 2
      fi
      deps_mode=1
      deps="$2"
      shift
      ;;
    -*)
      echo "affected: unknown option $1" >&2
      exit 2
      ;;
    *) paths+=("${1#./}") ;;
  esac
  shift
done

if [ "$deps_all" = 1 ]; then
  if [ "$deps_mode" = 1 ] || [ "$not" = 1 ] || [ "${#paths[@]}" -gt 0 ]; then
    echo "affected: --deps-all takes no suite, no --deps, no --not and no paths" >&2
    exit 2
  fi
  for ((t = 0; t < n; t++)); do
    while IFS= read -r x; do echo "${names[t]} $x"; done < <(suite_folders "$t")
  done
  exit 0
fi

if [ "$deps_mode" = 1 ]; then
  if [ "$not" = 1 ] || [ "${#paths[@]}" -gt 0 ]; then
    echo "affected: --deps takes a suite name only (no --not, no paths)" >&2
    exit 2
  fi
  target=-1
  for ((i = 0; i < n; i++)); do
    if [ "${names[i]}" = "$deps" ]; then target=$i; fi
  done
  if [ "$target" -lt 0 ]; then
    echo "affected: unknown suite '$deps'" >&2
    exit 2
  fi
  suite_folders "$target"
  exit 0
fi

if [ "${#paths[@]}" -eq 0 ]; then
  status="$(git status --porcelain --untracked-files=all)" || {
    echo "affected: git status failed" >&2
    exit 2
  }
  while IFS= read -r line; do
    p="${line:3}"
    [ -n "$p" ] || continue
    p="${p#\"}"
    p="${p%\"}"
    case "$p" in
      *" -> "*) paths+=("${p%% -> *}" "${p#* -> }") ;;
      *) paths+=("$p") ;;
    esac
  done <<< "$status"
fi

tool_reads_load
for path in ${paths[@]+"${paths[@]}"}; do
  mark "$path"
  mark_tools "$path"
done
if [ "$every" = 1 ]; then
  for ((i = 0; i < n; i++)); do sel[i]=1; done
fi

if [ "$not" = 1 ]; then
  line=""
  for ((i = 0; i < n; i++)); do
    if [ "${sel[i]}" = 0 ]; then line+="${names[i]} "; fi
  done
  echo "${line% }"
else
  for ((i = 0; i < n; i++)); do
    if [ "${sel[i]}" = 1 ]; then echo "${names[i]}"; fi
  done
fi
exit 0
