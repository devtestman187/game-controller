#!/usr/bin/env bash
# Tests the file of the shared memory (tools/check-memory.sh), part 2 of 2: two writers lose nothing; a cut or old line
# is no pass; a long file is cut back; removing a worktree keeps its passes; tools whose versions cannot be read share
# nothing. Part 1 is check-memory-test.sh.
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

# A cut line is no pass, and it does not spoil the next line written after it.
forget
at "$repo" -- protocol
line="$(grep -h "^protocol"$'\t' "$memory" 2> /dev/null | tail -n 1)"
printf '%s' "${line:0:${#line}-4}" > "$memory"
at "$other" -- protocol
check "a cut line is not a pass" is protocol ""
at "$repo" -- protocol
check "the line written after a cut line is whole" is "" protocol

forget
at "$repo" -- protocol
line="$(grep -h "^protocol"$'\t' "$memory" 2> /dev/null | tail -n 1)"
printf '%s\t1000000000\n' "${line%$'\t'*}" > "$memory"
at "$other" -- protocol
check "a line older than the age limit is not a pass" is protocol ""

key=0123456789012345678901234567890123456789

forget
write="for i in {1..30}; do cache_record \"\$WHO-\$i\" $key; done"
WHO=one in_tree "$repo" "$write" &
first=$!
WHO=two in_tree "$other" "$write" &
wait "$first" "$!"
found="$(in_tree "$repo" "n=0; for w in one two; do for i in {1..30}; do cache_find \$w-\$i $key && n=\$((n+1)); done; done; echo \$n")"
check "two writers at once lose nothing (found $found of 60)" [ "$found" = 60 ]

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
