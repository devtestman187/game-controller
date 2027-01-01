# The remembered passes of tools/selftest.sh: sourced by it, never run on its own, and only inside a cached check
# (check-cache.sh exports SELFTEST_PASSES) over tools/tests. A script's key covers the check files, the paths of its row
# in tools/tests/outside-reads.txt (the whole repo for a * row, no row or no table) and those of its row in
# tools/tests/inside-reads.txt (all of tools/ without one): affected.sh --script-reads. A script whose key equals that
# of a recorded pass is not run: its line says when it passed. Only an exit 0 is recorded, and only when the key taken
# again after the run is still the same.
# Uses selftest.sh's variables: scripts, passes, remembered, tmp; needs bash 4.
# The file is the memory every worktree shares: one "<script><TAB><key><TAB><epoch>" line per pass (check-memory.sh).

root="$(pwd)"
. tools/check-cache.sh
unset SELFTEST_PASSES # check-cache.sh exports it again; the test scripts must not inherit it
cache_file="$passes"

declare -A script_folders=() set_keys=()
script_keys=() # script_keys[k]: scripts[k]'s key before the run, empty when it has none

while read -r name folders; do
  script_folders[$name]="$folders"
done < <(bash tools/affected.sh --script-reads "${scripts[@]##*/}")

# folders_key <folders>: sets cache_key from a space-separated folder list, none for an empty one.
folders_key() {
  local -a list=()
  cache_key=""
  [ -n "$1" ] || return 0
  read -ra list <<< "$1"
  content_key "${list[@]}"
}

# Each distinct folder list is hashed once before the run, KEYS_AT_ONCE at a time: a key takes git most of a second, and
# nearly every script has its own list. One that could not be written is no key.
KEYS_AT_ONCE=8
version_line # once here, not in each of them
lists=0
for k in "${!scripts[@]}"; do
  folders="${script_folders[${scripts[k]##*/}]:-}"
  [ -n "$folders" ] && [ "$folders" != '!' ] || continue # a ! row reads git state: no key
  [ -z "${set_keys[$folders]+x}" ] || continue
  set_keys[$folders]="$tmp/key-$lists"
  { folders_key "$folders" && printf '%s\n' "$cache_key" > "$tmp/key-$lists"; } &
  lists=$((lists + 1))
  [ $((lists % KEYS_AT_ONCE)) != 0 ] || wait
done
wait
for folders in "${!set_keys[@]}"; do
  set_keys[$folders]="$(cat "${set_keys[$folders]}" 2> /dev/null)"
done

for k in "${!scripts[@]}"; do
  name="${scripts[k]##*/}"
  script_keys[k]="${set_keys[${script_folders[$name]:-none}]:-}"
  if [ -n "${script_keys[k]}" ] && cache_find "$name" "${script_keys[k]}"; then
    remembered[k]="$(ago_text $(($(date +%s) - cache_epoch)))"
  fi
done

# record_pass <k>: scripts[k] has just passed: remembered if its key is still the one from before the run.
record_pass() {
  local name="${scripts[$1]##*/}"
  [ -n "${script_keys[$1]:-}" ] || return 0
  folders_key "${script_folders[$name]}"
  [ "$cache_key" = "${script_keys[$1]}" ] || return 0
  cache_record "$name" "$cache_key"
}
