# The tools suite's outside reads (tools/tests/outside-reads.txt), for tools/affected.sh: sourced by it, never run on
# its own. The one parser of the table, the paths of one test script's row and of the whole tools suite, the
# --script-reads lines and the rule that selects the tools suite for a change to a listed path.
# Uses affected.sh's variables (the current directory is the repository root): n, names, sel.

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

# print_script_reads <script>...: --script-reads. One "<script> <folder>..." line per tools test script, what its own
# key covers: tools and its row's paths, or "." (selftest-remember.sh), or "!" for a ! row (no key). A missing table
# gives "." for all.
print_script_reads() {
  local s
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
