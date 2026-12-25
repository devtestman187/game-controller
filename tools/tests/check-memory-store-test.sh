#!/usr/bin/env bash
# Tests the file of the shared memory (tools/check-memory.sh), part 2 of 2: two writers lose nothing, also when both
# trim; a cut or old line is no pass; a lock left behind is removed; a long file is cut back; removing a worktree keeps
# its passes; tools whose versions cannot be read share nothing. Part 1 is check-memory-test.sh.
#
#   bash tools/tests/check-memory-store-test.sh
#
# The setup is in tools/tests/check-memory-lib.sh. Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
. "$(dirname "$0")/check-memory-lib.sh"

rm "$sdk/bin/cache/flutter.version.json"
at "$repo" -- protocol
at "$other" -- protocol
check "tools whose version cannot be read share nothing" is protocol ""
at "$other" -- protocol
check "and still remember in their own worktree" is "" protocol
versions

key=0123456789012345678901234567890123456789

# The cases on the file alone run in one shell, without a whole check: each prints ok when it holds.
forget
mapfile -t ok < <(in_tree "$repo" "k=$key"'
  cache_record part $k
  cache_find part $k && echo ok || echo no
  line="$(< "$cache_file")"
  printf %s "${line:0:${#line}-4}" > "$cache_file" # cut by a writer that died
  cache_find part $k && echo no || echo ok
  cache_record next $k
  cache_find next $k && echo ok || echo no
  printf "old\t%s\t1000000000\n" $k >> "$cache_file"
  cache_find old $k && echo no || echo ok
  mkdir "$cache_file.lock"
  MEMORY_LOCK_TRIES=2 # not the 10 s of a real writer
  cache_record first $k
  [ ! -d "$cache_file.lock" ] && cache_find first $k && echo ok || echo no')
check "a whole line is a pass" [ "${ok[0]:-}" = ok ]
check "a cut line is not a pass" [ "${ok[1]:-}" = ok ]
check "the line written after a cut line is whole" [ "${ok[2]:-}" = ok ]
check "a line older than the age limit is not a pass" [ "${ok[3]:-}" = ok ]
check "a lock left behind is removed and the pass is still written" [ "${ok[4]:-}" = ok ]

# two_writers <passes each> [setting;]: both worktrees record at once; sets found to the new names with a whole line.
two_writers() {
  local write="${2:-} for i in {1..$1}; do cache_record \"\$WHO-\$i\" $key; done" first
  WHO=one in_tree "$repo" "$write" &
  first=$!
  WHO=two in_tree "$other" "$write" &
  wait "$first" "$!"
  # Counted in one pass over the file: a cache_find per name takes seconds.
  found="$(awk -F '\t' 'NF == 3 && $1 ~ /^(one|two)-/ && length($2) == 40 && length($3) == 10 && !seen[$1]++ { n++ }
    END { print n + 0 }' "$memory")"
}

forget
two_writers 12
check "two writers at once lose nothing (found $found of 24)" [ "$found" = 24 ]

forget
now="$(date +%s)"
for ((i = 0; i < 100; i++)); do printf 'old-%s\t%s\t%s\n' "$i" "$key" "$now"; done > "$memory"
two_writers 8 "MEMORY_MAX_LINES=100; MEMORY_KEEP_LINES=80;"
kept="$(wc -l < "$memory" | tr -d ' ')"
check "two writers that both trim lose no new pass (found $found of 16, kept $kept)" \
  eval '[ "$found" = 16 ] && [ "$kept" -le 100 ]'

forget
now="$(date +%s)"
for ((i = 0; i < 6000; i++)); do printf 'old-%s\t%s\t%s\n' "$i" "$key" "$now"; done > "$memory"
in_tree "$repo" "cache_record newest $key"
kept="$(wc -l < "$memory" | tr -d ' ')"
newest="$(in_tree "$repo" "cache_find newest $key && ! cache_find old-0 $key && cache_find old-5999 $key && echo yes")"
check "a long file is cut back to the newest lines (kept $kept)" eval '[ "$kept" -le 5000 ] && [ "$newest" = yes ]'

forget
at "$other" -- protocol
git -C "$repo" worktree remove --force "$other" > /dev/null 2>&1
at "$repo" -- protocol
check "removing the worktree that passed keeps its pass" eval '[ ! -d "$other" ] && is "" protocol'

finish
