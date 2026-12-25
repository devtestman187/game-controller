# The memory of passed check parts, shared by every worktree of this repo on this machine: sourced by
# tools/check-cache.sh, never run on its own. Uses its sourcer's variable root.
#
# The file is check-memory.tsv in the repo's common git folder (outside every worktree, so `git worktree remove` cannot
# delete it): one "<name><TAB><key><TAB><epoch>" line per pass. A name is a check.sh part or a tools/tests script. Only
# a whole line with a 40-digit key and a 10-digit time counts, so a cut or broken line is never a pass. A line older
# than MEMORY_MAX_DAYS is no pass either; past MEMORY_MAX_LINES lines the file is cut back to the newest
# MEMORY_KEEP_LINES. Writers take a small lock of their own (a check can run without the machine lock). A writer that
# has waited 10 s for it goes on without it: that can lose a pass, but never invent one.

MEMORY_MAX_DAYS=14
MEMORY_MAX_LINES=5000
MEMORY_KEEP_LINES=4000
MEMORY_LOCK_TRIES=100 # a tenth of a second each
SECS_PER_MIN=60
SECS_PER_HOUR=3600
SECS_PER_DAY=86400

# memory_path: sets cache_file; outside a git work tree (no key is made there) it stays inside the folder.
memory_path() {
  local common
  cache_file="$root/.dart_tool/check-cache.tsv"
  common="$(git -C "$root" rev-parse --git-common-dir 2> /dev/null)" && [ -n "$common" ] || return 0
  common="$(cd "$root" && cd "$common" && pwd)" && cache_file="$common/check-memory.tsv"
}
memory_path

# memory_since: the oldest time that still counts.
memory_since() { echo $(($(date +%s) - MEMORY_MAX_DAYS * SECS_PER_DAY)); }

# cache_find <name> <key>: 0 when the memory records that pass; sets cache_epoch.
cache_find() {
  cache_epoch="$(awk -F '\t' -v s="$1" -v k="$2" -v min="$(memory_since)" \
    'NF == 3 && $1 == s && $2 == k && length($3) == 10 && $3 ~ /^[0-9]+$/ && $3 + 0 >= min + 0 { t = $3 }
     END { if (t != "") print t }' "$cache_file" 2> /dev/null)"
  [ -n "$cache_epoch" ]
}

# cache_record <name> <key>: after a passing run, appends its line. A line cut by a writer that died is closed first.
cache_record() {
  [ -n "$2" ] || return 0
  local lock="$cache_file.lock" held=0 i
  mkdir -p "${cache_file%/*}" 2> /dev/null
  for ((i = 0; i < MEMORY_LOCK_TRIES; i++)); do
    mkdir "$lock" 2> /dev/null && held=1 && break
    sleep 0.1
  done
  # Left by a writer that died: removed for the next one; this append goes on without it.
  [ "$held" = 1 ] || rmdir "$lock" 2> /dev/null
  {
    [ ! -s "$cache_file" ] || [ -z "$(tail -c 1 "$cache_file")" ] || printf '\n' >> "$cache_file"
  } && printf '%s\t%s\t%s\n' "$1" "$2" "$(date +%s)" >> "$cache_file" ||
    echo "check: could not write the result memory $cache_file (the part still passed)" >&2
  if [ "$held" = 1 ]; then
    memory_trim
    rmdir "$lock" 2> /dev/null
  fi
  return 0
}

# memory_trim: past MEMORY_MAX_LINES, keeps the newest whole, recent lines (write and rename); the lock is held.
memory_trim() {
  local lines
  lines="$(wc -l < "$cache_file" 2> /dev/null)" || return 0
  [ "$lines" -gt "$MEMORY_MAX_LINES" ] || return 0
  awk -F '\t' -v min="$(memory_since)" 'NF == 3 && length($3) == 10 && $3 + 0 >= min + 0' "$cache_file" |
    tail -n "$MEMORY_KEEP_LINES" > "$cache_file.tmp" && mv "$cache_file.tmp" "$cache_file"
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
