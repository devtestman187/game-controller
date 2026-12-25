# The result cache of tools/check.sh: sourced by check.sh when caching is on (the default; --no-cache or
# CHECK_CACHE=0 turn it off), never run on its own. A suite is skipped when its key equals the key of a
# recorded passing run of it, in this or any other worktree of the repo (tools/check-memory.sh holds the passes).
# The key hashes the path and the bytes on disk (line endings too) of the suite's inputs: the files of its
# package and of every package it depends on (tools/affected.sh --deps-all, read once per check), plus
# the check scripts, pubspec.yaml and pubspec.lock. A dirty tree counts, so an
# uncommitted edit or a rename changes the key. phone's key leaves out controller_app/ios/GodotMap/.
# Of the git-ignored files, two kinds count: a pubspec_overrides.yaml in a listed folder, and, for newgame and
# iospack, the names of those under newgame/ (the pack test looks at them).
# The tools suite's tests read repo files outside tools/, so its folders are tools/ and the paths that
# tools/tests/outside-reads.txt lists (affected.sh --deps-all, as for every suite). A script with no row, a * row or
# no table makes it the whole repo. Files are those `git ls-files -co --exclude-standard` lists (tracked, changed
# and new untracked files; a deleted file is left out).
# The runner suite (the frozen runner's script self-tests) keys on tools/ only: the path and content of every
# file under tools/, plus the same check files; an edit outside tools/ does not rerun it.
# A tools or runner run narrowed by SELFTEST_ONLY (runner: or SELFTEST_SKIP) has no key: it is never a pass.
# Every key also holds the tool versions (version_line); when those cannot be read, the worktree's own path too, so
# nothing is shared. format and analyze are never cached. Outside every key: other git-ignored files, the date, other
# tools, HOME, the worktree's path and the machine lock.
# Race: a suite is recorded only when its key, taken again after it passed, equals the key taken before the
# run (cache_record_if_same), so an edit made during the run is never recorded as a pass.
# Inside the tools suite, selftest.sh also remembers each script's pass under that script's own key
# (tools/selftest-remember.sh, in the same shared file), so a rerun runs only what did not pass.
# Uses check.sh's variables: root, cached.

. "${BASH_SOURCE[0]%/*}/check-memory.sh" # cache_file, cache_find, cache_record, cached_line, ago_text
cached=0 # the suites skipped so far, for the summary line
# The files every key covers beside its folders (tools/newgame-tests.sh reads this list too).
key_files=(tools/check.sh tools/check-par.sh tools/check-cache.sh tools/check-memory.sh pubspec.yaml pubspec.lock)
# tools/selftest.sh remembers each script's pass in the same file; without the variable (--no-cache) it runs them all.
export SELFTEST_PASSES="$cache_file"
# content_key's line endings, read once per folder list (bash 4; only selftest-remember.sh calls it).
[ "${BASH_VERSINFO[0]}" -lt 4 ] || declare -A eol_memo=()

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
  if [ ${#folders[@]} -eq 0 ] || { [ "$1" = tools ] && reads_git_state; } || narrowed "$1" ||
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
  override_files "${folders[@]}"
  files+=(${overrides[@]+"${overrides[@]}"})
  local ignored=""
  case "$1" in newgame | iospack) ignored="$(ignored_sources)" ;; esac
  # The versions line, then one "<blob> <path>" line per file: a rename changes the key even when the order of the
  # contents does not.
  version_line
  cache_key="$(cd "$root" && { echo "$cache_versions" && echo "$ignored" &&
    { [ ${#files[@]} -eq 0 ] || blob_lines "${files[@]}"; }; } | git hash-object --stdin)"
}

# override_files <folder>...: sets overrides to the git-ignored pubspec_overrides.yaml files of the root and folders.
override_files() {
  local folder f; overrides=()
  for folder in . "$@"; do
    f="${folder#./}/pubspec_overrides.yaml"
    [ ! -f "$root/${f#./}" ] || overrides+=("${f#./}")
  done
}

# narrowed <suite>: 0 when the caller's environment makes selftest.sh leave scripts of the suite out.
narrowed() {
  case "$1" in
    tools) [ -n "${SELFTEST_ONLY:-}" ] ;;
    runner) [ -n "${SELFTEST_ONLY:-}${SELFTEST_SKIP:-}" ] ;;
    *) return 1 ;;
  esac
}

# ignored_sources: the git-ignored files under newgame/ that a pack could take (no dot folder, not build/).
ignored_sources() {
  git -C "$root" -c core.quotePath=off ls-files -o -i --exclude-standard -- newgame |
    awk '!/\/\./ && !/^newgame\/build\// { print "ignored " $0 }'
}

# reads_git_state: 0 when a row of the outside-reads table has ! among its paths.
reads_git_state() {
  awk -F '|' '!/^[[:space:]]*#/ && $2 ~ /(^|[[:space:]])!([[:space:]]|$)/ { found = 1 } END { exit !found }' \
    "$root/tools/tests/outside-reads.txt" 2> /dev/null
}

# version_line: sets cache_versions to the line of tool versions every remembered key holds, read once per process:
# Flutter and Dart from the SDK's version files (starting flutter is slow), git, bash, the system, the file name and
# size of the Godot program when GODOT is set, and CHECK_TEST_CONCURRENCY when set. What cannot be read is "unknown";
# then, or when dart is not the one beside flutter, the line holds this worktree's path, so no other one shares it.
cache_versions=""
version_line() {
  [ -z "$cache_versions" ] || return 0
  local bin f text flutter=unknown dart=unknown git="" dart_bin size
  bin="$(command -v "${CHECK_FLUTTER:-flutter}" 2> /dev/null)"
  [ ! -L "$bin" ] || bin="$(readlink -f "$bin")"
  dart_bin="$(command -v "${CHECK_DART:-dart}" 2> /dev/null)"
  [ ! -L "$dart_bin" ] || dart_bin="$(readlink -f "$dart_bin")"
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
  cache_versions+=" os=${OSTYPE:-unknown}"
  if [ -n "${GODOT:-}" ]; then
    size=""
    [ ! -r "$GODOT" ] || size="$(wc -c < "$GODOT")"
    cache_versions+=" godot=${GODOT##*[/\\]}:${size//[[:space:]]/}"
  fi
  [ -z "${CHECK_TEST_CONCURRENCY:-}" ] || cache_versions+=" concurrency=$CHECK_TEST_CONCURRENCY"
  if [ "$flutter" = unknown ] || [ "$dart" = unknown ] || [ "$bin" != "${dart_bin%/*}" ]; then
    cache_versions+=" only-in=$root"
  fi
  cache_versions="${cache_versions//[$'\r\n']/ }"
}

# blob_lines <file>...: one "<blob> <path>" line per file, of the bytes on disk, so another line ending is another blob
# (the current directory is the repository root).
blob_lines() {
  printf '%s\n' "$@" | git hash-object --no-filters --stdin-paths | paste -d ' ' - <(printf '%s\n' "$@")
}

# content_key <folder>...: sets cache_key to a hash of one "<blob> <path>" line per file under the folders and the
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
  override_files "$@"
  [ ${#overrides[@]} -eq 0 ] || cache_key+=$'\n'"$(cd "$root" && blob_lines "${overrides[@]}")"
  version_line
  # The index's blobs say nothing about the line endings on disk, so those are part of the key.
  local folders="${spec[*]}"
  if [ -z "${eol_memo[$folders]:-}" ]; then
    eol_memo[$folders]="$(cd "$root" && eol_lines "${spec[@]}" | git hash-object --stdin)"
  fi
  cache_key="$(git hash-object --stdin <<< "$cache_versions"$'\n'"$cache_key"$'\n'"${eol_memo[$folders]}")"
}

# eol_lines <pathspec>...: one "<line ending on disk> <path>" line per file; a file of mixed endings also gives the
# hash of its bytes.
eol_lines() {
  local list f
  list="$(git -c core.quotePath=off ls-files --eol -co --exclude-standard -- "$@" |
    awk -F '\t' '{ split($1, a, / +/); print a[2] "\t" $2 }' | LC_ALL=C sort -u)"
  printf '%s\n' "$list"
  while IFS= read -r f; do
    [ -z "$f" ] || git hash-object --no-filters -- "$f"
  done < <(awk -F '\t' '$1 == "w/mixed" { print $2 }' <<< "$list")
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

# cache_record_if_same <suite> <key>: after a passing run, records the suite under <key> (taken before the
# run) only if the key computed again now is equal, so a tree edited during the run is not recorded.
# It overwrites cache_key; call it after the lookup's key was saved.
cache_record_if_same() {
  [ -n "$2" ] || return 0
  suite_key "$1"
  [ "$cache_key" = "$2" ] || return 0
  cache_record "$1" "$2"
}
