# What the tools test scripts read, outside tools/ (tools/tests/outside-reads.txt) and inside it
# (tools/tests/inside-reads.txt), for tools/affected.sh: sourced by it, never run on its own. The one parser of the two
# tables, the paths of one test script's rows and of the whole tools suite, the --script-reads lines and the rule that
# selects the tools suite for a change to a listed path.
# Uses affected.sh's variables (the current directory is the repository root): n, names, sel.

declare -A tool_row=() inside_row=()

# rows_load <table> <array>: the one parser of both tables. Sets <array>[<script>] to the paths field of its rows.
# Fails when the table is missing.
rows_load() {
  local name paths reason
  local -n into="$2"
  into=()
  [ -f "$1" ] || return 1
  while IFS='|' read -r name paths reason || [ -n "$name" ]; do
    name="${name//[[:space:]]/}"
    case "$name" in '' | \#*) continue ;; esac
    paths="${paths//$'\r'/}"
    [ -n "${paths//[[:space:]]/}" ] || paths='*'
    into[$name]+=" $paths"
  done < "$1"
}

tool_rows_load() { rows_load tools/tests/outside-reads.txt tool_row; }

# inside_reads <script>: sets inside to what one script reads inside tools/: itself, what runs and remembers it and the
# paths of its row (a @name stands for the paths of that row), or all of tools/, the safe side, when it has no row, a
# *, or a set, file or folder that is not there (the key would leave it out without a word).
inside=()
inside_reads() {
  local p
  local -a list=()
  inside=(tools)
  read -ra list <<< "${inside_row[$1]:-}"
  [ "${#list[@]}" -gt 0 ] || return 0
  local -a found=("tools/tests/$1" tools/selftest.sh tools/selftest-remember.sh tools/affected-reads.sh) set=()
  for p in "${list[@]}"; do
    case "$p" in
      @*) read -ra set <<< "${inside_row[$p]:-*}" ;;
      *) set=("$p") ;;
    esac
    for p in "${set[@]}"; do [ -e "$p" ] || return 0; done # a * or a set within a set is no file either
    found+=("${set[@]}")
  done
  inside=("${found[@]}")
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
# key covers (selftest-remember.sh): what it reads inside tools/ and its outside row's paths, or "." for the whole repo,
# or "!" for a ! row (no key). Without the outside table that is "." for all, without the inside one all of tools/.
print_script_reads() {
  local s
  tool_rows_load || true
  rows_load tools/tests/inside-reads.txt inside_row || true
  for s in "$@"; do
    script_reads "$s"
    if [[ " ${tool_row[$s]:-} " == *[[:space:]]'!'[[:space:]]* ]]; then
      echo "$s !"
    elif [ "${reads[*]:-}" = . ]; then
      echo "$s ."
    else
      inside_reads "$s"
      echo "$s ${inside[*]}${reads[*]:+ ${reads[*]}}"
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
