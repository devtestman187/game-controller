#!/usr/bin/env bash
# Tests tools/refusals.dart on refused Read, Glob and Grep calls. Owner decision (Dec 1): a refused read is COUNTED
# for any path, a missing path too: it is recorded, but it never stops a job or needs sign-off. Write, Edit and
# NotebookEdit stay STOP for any path, and a Read whose path is not a string stays STOP.
#   bash tools/tests/refusals-read-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/refusals-read-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0
out="$tmp/out.txt"
synthetic_tree=/work/tree

report() { # report <name> <ok 0|1> <detail>
  if [ "$2" = 0 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1 $3"
    fails=$((fails + 1))
  fi
}
run() { # run <log> <tree> : stdout in $out, exit code in rc
  # Git Bash would rewrite a tree such as /work/tree into a Windows path before dart sees it: keep it as given.
  rc=0
  MSYS_NO_PATHCONV=1 dart tools/refusals.dart "$1" --tree "$2" > "$out" 2> "$tmp/err.txt" || rc=$?
}
tool() { # tool <case name> <COUNTED|STOP> <tool_name> <tool_input JSON>: one denial and its expected class
  printf '%s\t%s\n' "$1" "$2" >> "$tmp/cases.txt"
  printf '%s,\n' "{\"tool_name\": \"$3\", \"tool_input\": $4}" >> "$tmp/denials.txt"
}

# Reads outside the tree, through ~ or $HOME, with a .. climb, or with no path: COUNTED.
tool read-drive-path COUNTED Read '{"file_path": "C:/x/y"}'
tool read-tilde-path COUNTED Read '{"file_path": "~/x"}'
tool read-home-variable COUNTED Read '{"file_path": "$HOME/x"}'
tool read-dotdot-climb COUNTED Read '{"file_path": "../x"}'
tool read-no-path COUNTED Read '{}'
tool grep-other-folder COUNTED Grep '{"pattern": "x", "path": "E:/other"}'
tool glob-etc COUNTED Glob '{"pattern": "*", "path": "/etc"}'
# Writes, edits and notebook edits stay STOP for any path; a Read with a path that is not a string stays STOP.
tool write-drive-path STOP Write '{"file_path": "C:/x/y", "content": "x"}'
tool edit-outside-path STOP Edit '{"file_path": "/etc/hosts", "old_string": "a", "new_string": "b"}'
tool notebook-edit STOP NotebookEdit '{"notebook_path": "E:/x.ipynb", "new_source": "x"}'
tool read-path-not-string STOP Read '{"file_path": 5}'

# Bash denials (rule 6, owner decision Dec 1): a path outside the tree is COUNTED when every other rule passes.
tool bash-grep-e-outside-path COUNTED Bash '{"command": "grep -e foo /etc/passwd"}'
tool bash-cat-climb-outside-tree COUNTED Bash '{"command": "cat ../../x"}'
tool bash-cat-tilde-path COUNTED Bash '{"command": "cat ~/x"}'
# $HOME is a variable (rule 8), so its literal form stays STOP by design; the other guards stay STOP as before.
tool bash-cat-home-variable STOP Bash '{"command": "cat $HOME/x"}'
tool bash-redirect-to-tmp STOP Bash '{"command": "cat x > /tmp/y"}'
tool bash-assignment-prefix STOP Bash '{"command": "A=1 cat x"}'
tool bash-home-underscore-variable STOP Bash '{"command": "cat $HOME_X"}'
tool bash-env-prefix STOP Bash '{"command": "env cat x"}'

{
  printf '%s\n' '{"num_turns": 40, "duration_ms": 60000, "permission_denials": ['
  sed '$ s/,$//' "$tmp/denials.txt"
  printf '%s\n' ']}'
} > "$tmp/denials.json"
run "$tmp/denials.json" "$synthetic_tree"

# 19 denials: 10 COUNTED and 9 STOP, so the exit code is 1.
ok=0
[ "$(tail -n 1 "$out")" = "refusals: 19 stop 9 counted 10" ] || ok=1
[ "$rc" = 1 ] || ok=1
report read-glob-grep-total-and-exit-code "$ok" "(rc $rc, last: $(tail -n 1 "$out"))"
k=0
while IFS=$'\t' read -r name want_class; do
  k=$((k + 1))
  got="$(sed -n "${k}p" "$out" | cut -d ' ' -f 2)"
  ok=0
  [ "$got" = "$want_class" ] || ok=1
  report "$name" "$ok" "(want $want_class, got $got: $(sed -n "${k}p" "$out"))"
done < "$tmp/cases.txt"

[ "$fails" = 0 ] || exit 1
