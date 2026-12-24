# The result cache of tools/check.sh: sourced by check.sh when caching is on (the default; --no-cache or
# CHECK_CACHE=0 turn it off), never run on its own. A suite is skipped when its key equals the key of a
# recorded passing run of it. The key hashes the path and content of the suite's inputs: the files of its
# package and of every package it depends on (tools/affected.sh --deps-all, read once per check), plus
# tools/check.sh, tools/check-par.sh, tools/check-cache.sh and pubspec.lock. A dirty tree counts, so an
# uncommitted edit or a rename changes the key. phone's key leaves out controller_app/ios/GodotMap/.
# The tools suite's tests read repo files outside tools/, so its folders are tools/ and the paths that
# tools/tests/outside-reads.txt lists (affected.sh --deps-all, as for every suite). A script with no row, a * row or
# no table makes it the whole repo. Files are those `git ls-files -co --exclude-standard` lists (tracked, changed
# and new untracked files; a deleted file is left out).
# The runner suite (the frozen runner's script self-tests) keys on tools/ only: the path and content of every
# file under tools/, plus the same four files; an edit outside tools/ does not rerun it.
# Every key also holds the tool versions (version_line). format and analyze are never cached. A key is complete over
# repo files and those versions only: git-ignored files, the date, other tools, HOME and the machine lock are outside.
# Race: a suite is recorded only when its key, taken again after it passed, equals the key taken before the
# run (cache_record_if_same), so an edit made during the run is never recorded as a pass.
# The cache file is .dart_tool/check-cache.tsv: one "<suite><TAB><key><TAB><epoch>" line per suite.
# Inside the tools suite, selftest.sh also remembers each script's pass under that script's own key
# (tools/selftest-remember.sh, .dart_tool/selftest-passes.tsv), so a rerun runs only what did not pass.
# Uses check.sh's variables: root, cached.

cache_file="$root/.dart_tool/check-cache.tsv"
SECS_PER_MIN=60
SECS_PER_HOUR=3600
SECS_PER_DAY=86400
cached=0 # the suites skipped so far, for the summary line
# The files every key covers beside its folders (tools/newgame-tests.sh reads this list too).
key_files=(tools/check.sh tools/check-par.sh tools/check-cache.sh pubspec.lock)
# tools/selftest.sh remembers each script's pass in this file; without the variable (--no-cache) it runs them all.
export SELFTEST_PASSES="$root/.dart_tool/selftest-passes.tsv"

# load_suite_folders: one `affected.sh --deps-all` pass for the whole check.sh process: it sets
# cache_deps_<suite> to the suite's folders, one per line (what `affected.sh --deps <suite>` prints). Later
# keys, including the one taken again after a run, reuse them. A failed pass leaves them empty: no key.
cache_deps_loaded=0
load_suite_folders() {
  local suite folder var
  [ "$cache_deps_loaded" = 0 ] || return 0
  cache_deps_loaded=1
  while read -r suite folder; do
    [ -n "$folder" ] || continue
    var="cache_deps_$suite"
    printf -v "$var" '%s%s\n' "${!var:-}" "$folder"
  done < <(bash "$root/tools/affected.sh" --deps-all)
}

# suite_key <suite>: sets cache_key to the hash of the suite's inputs. The key is a hash of one "<blob> <path>"
# line per listed file, so it changes with any file's path and content; a deleted file is left out.
suite_key() {
  local folder f var
  local -a folders=()
  if [ "$1" = runner ]; then
    folders=(tools) # the runner scripts and their tests only, plus the four files below
  else
    load_suite_folders
    var="cache_deps_$1"
    while IFS= read -r folder; do
      [ -n "$folder" ] || continue
      folders+=("$folder")
      # A git pathspec with a * matches whole paths only, so a folder pattern also needs what lies under it.
      case "$folder" in *'*'*) folders+=("$folder/*") ;; esac
    done <<< "${!var:-}"
  fi
  # No git work tree, or no folders from affected.sh: no safe key, so the suite is never cached. Nor is the tools
  # suite while a script of it has a ! row (it reads git state): selftest.sh then runs, and remembers the rest.
  if [ ${#folders[@]} -eq 0 ] || { [ "$1" = tools ] && reads_git_state; } ||
    ! git -C "$root" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    cache_key=""
    return 0
  fi
  # The committed iPhone pack lies under controller_app/ but no phone test reads it (iospack keys it).
  local -a left_out=()
  [ "$1" = phone ] && left_out=(':(exclude)controller_app/ios/GodotMap')
  # The files that exist, in ls-files order, repo-relative (never absolute, so worktrees share keys).
  local -a files=()
  while IFS= read -r -d '' f; do
    [ -f "$root/$f" ] && files+=("$f")
  done < <(cd "$root" && git ls-files -z -co --exclude-standard -- "${folders[@]}" "${key_files[@]}" \
    ${left_out[@]+"${left_out[@]}"})
  # The versions line, then one "<blob> <path>" line per file: a rename changes the key even when the order of the
  # contents does not.
  version_line
  cache_key="$(cd "$root" && { echo "$cache_versions" && { [ ${#files[@]} -eq 0 ] || blob_lines "${files[@]}"; }; } |
    git hash-object --stdin)"
}

# reads_git_state: 0 when a row of the outside-reads table has ! among its paths.
reads_git_state() {
  awk -F '|' '!/^[[:space:]]*#/ && $2 ~ /(^|[[:space:]])!([[:space:]]|$)/ { found = 1 } END { exit !found }' \
    "$root/tools/tests/outside-reads.txt" 2> /dev/null
}

# version_line: sets cache_versions to the line of tool versions every remembered key holds, read once per process:
# Flutter and Dart from the SDK's version files (starting flutter is slow), git, bash, and the file name of the Godot
# program when GODOT is set. What cannot be read is "unknown".
cache_versions=""
version_line() {
  [ -z "$cache_versions" ] || return 0
  local bin f text flutter=unknown dart=unknown git=""
  bin="$(command -v "${CHECK_FLUTTER:-flutter}" 2> /dev/null)"
  [ ! -L "$bin" ] || bin="$(readlink -f "$bin")"
  case "$bin" in
    */bin/*)
      bin="${bin%/*}"
      for f in "$bin/cache/flutter.version.json" "${bin%/bin}/version"; do
        [ -r "$f" ] && text="$(< "$f")" && flutter="$text" && break
      done
      f="$bin/cache/dart-sdk/version"
      [ -r "$f" ] && dart="$(< "$f")"
      ;;
  esac
  git="$(git --version 2> /dev/null)"
  cache_versions="versions flutter=$flutter dart=$dart git=${git:-unknown} bash=${BASH_VERSION:-unknown}"
  [ -z "${GODOT:-}" ] || cache_versions+=" godot=${GODOT##*[/\\]}"
  cache_versions="${cache_versions//[$'\r\n']/ }"
}

# blob_lines <file>...: one "<blob> <path>" line per file (the current directory is the repository root).
blob_lines() {
  printf '%s\n' "$@" | git hash-object --stdin-paths | paste -d ' ' - <(printf '%s\n' "$@")
}

# content_key <folder>...: sets cache_key to a hash of one "<blob> <path>" line per file under the folders and the four
# check files, as suite_key does, but quicker (selftest-remember.sh takes it after every script): a clean file's blob
# comes from the index, only changed and untracked files are read. Empty, so nothing is remembered, when git fails,
# a path needs quoting, or a file is marked assume-unchanged or skip-worktree (git would not notice its change).
content_key() {
  local f
  local -a spec=()
  for f in "$@" "${key_files[@]}"; do
    spec+=("$f")
    case "$f" in *'*'*) spec+=("$f/*") ;; esac
  done
  cache_key="$(cd "$root" && key_lines "${spec[@]}" | LC_ALL=C sort -u && [ "${PIPESTATUS[0]}" = 0 ])" || {
    cache_key=""
    return 0
  }
  version_line
  cache_key="$(git hash-object --stdin <<< "$cache_versions"$'\n'"$cache_key")"
}

# key_lines <pathspec>...: content_key's lines, unsorted; 1 when no safe key exists.
key_lines() {
  local flags index changed others f
  local -a dirty=()
  flags="$(git -c core.quotePath=off ls-files -v -- "$@")" || return 1
  if grep -q '^[a-zS] ' <<< "$flags"; then return 1; fi
  index="$(git -c core.quotePath=off ls-files -s -- "$@")" || return 1
  changed="$(git -c core.quotePath=off ls-files -m -o --exclude-standard -- "$@")" || return 1
  case $'\n'"$changed" in *$'\n"'*) return 1 ;; esac
  while IFS= read -r f; do
    [ -n "$f" ] && [ -f "$f" ] && dirty+=("$f")
  done <<< "$changed"
  # The index's clean files: "<mode> <blob> <stage><TAB><path>", without those listed as changed.
  awk -F '\t' 'NR == FNR { changed[$0] = 1; next } NF == 2 && !($2 in changed) { split($1, a, " "); print a[2] " " $2 }' \
    <(printf '%s\n' "$changed") <(printf '%s\n' "$index") || return 1
  # Which files git does not track counts too: a test may ask git ls-files about the real repository.
  others="$(git -c core.quotePath=off ls-files -o --exclude-standard -- "$@")" || return 1
  while IFS= read -r f; do
    [ -z "$f" ] || echo "untracked $f"
  done <<< "$others"
  if [ ${#dirty[@]} -gt 0 ]; then blob_lines "${dirty[@]}" || return 1; fi
}

# cache_lookup <suite>: 0 when the cache file records a passing run of the suite with the same key.
# Sets cache_key (empty for format and analyze, which are never cached) and cache_epoch (the run's time).
cache_lookup() {
  case "$1" in
    format | analyze)
      cache_key=""
      return 1
      ;;
  esac
  suite_key "$1"
  [ -n "$cache_key" ] || return 1
  cache_find "$1" "$cache_key"
}

# cache_find <name> <key>: 0 when the cache file records that pass; sets cache_epoch.
cache_find() {
  cache_epoch="$(awk -F '\t' -v s="$1" -v k="$2" \
    '$1 == s && $2 == k && $3 ~ /^[0-9]+$/ { t = $3 } END { if (t != "") print t }' "$cache_file" 2> /dev/null)"
  [ -n "$cache_epoch" ]
}

# cached_line <suite>: prints the CACHED line for a suite that cache_lookup found, and counts it.
cached_line() {
  printf 'CACHED  %-11s (passed %s)\n' "$1" "$(ago_text $(($(date +%s) - cache_epoch)))"
  cached=$((cached + 1))
}

# ago_text <secs>: how long ago, as "42s ago", "7m ago", "3h ago" or "2d ago".
ago_text() {
  if [ "$1" -lt "$SECS_PER_MIN" ]; then
    echo "$1s ago"
  elif [ "$1" -lt "$SECS_PER_HOUR" ]; then
    echo "$(($1 / SECS_PER_MIN))m ago"
  elif [ "$1" -lt "$SECS_PER_DAY" ]; then
    echo "$(($1 / SECS_PER_HOUR))h ago"
  else
    echo "$(($1 / SECS_PER_DAY))d ago"
  fi
}

# cache_record <suite> <key>: after a passing run, rewrites the cache file with the suite's row and the
# other valid rows kept. It writes a temporary file and moves it over, so a reader never sees half a file.
# Only the parent shell records, one suite at a time.
cache_record() {
  [ -n "$2" ] || return 0
  mkdir -p "$root/.dart_tool" &&
    {
      [ -f "$cache_file" ] && awk -F '\t' -v s="$1" 'NF == 3 && $1 != s && $3 ~ /^[0-9]+$/' "$cache_file"
      printf '%s\t%s\t%s\n' "$1" "$2" "$(date +%s)"
    } > "$cache_file.tmp" && mv "$cache_file.tmp" "$cache_file" ||
    echo "check: could not write the result cache $cache_file (the suite still passed)" >&2
}

# cache_record_if_same <suite> <key>: after a passing run, records the suite under <key> (taken before the
# run) only if the key computed again now is equal, so a tree edited during the run is not recorded.
# It overwrites cache_key; call it after the lookup's key was saved.
cache_record_if_same() {
  [ -n "$2" ] || return 0
  suite_key "$1"
  [ "$cache_key" = "$2" ] || return 0
  cache_record "$1" "$2"
}
