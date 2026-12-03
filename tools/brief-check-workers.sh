# Sourced by tools/brief-check.sh, not run on its own: the worker rule of the guards1 batch. A worker
# runs with the repository and its edit tools only, so a numbered do: line that asks it for one of
# these FAILs before the job starts: a git write (apply, add, commit, checkout, restore, reset,
# stash, rm, mv, push), export or VAR=value or env NAME, set the variable, rm/mv/cp/tee, a redirect
# to a file, sed -i, patch, print or debugPrint, kill, dart run or dart format, a .patch file, and a
# path outside the worktree unless the brief's read: line holds that folder. A line that negates the term in its sentence
# (never, no, not, don't, without, avoid, nor; a sentence ends at ". " or ";") or quotes it in backticks
# passes. Uses the parent's field and fail.
#   workers_check <job> <brief>   FAIL worker <job>: do: line <n> asks for <what>: <the line, 120 chars>

WORKER_NEG='(^|[^A-Za-z])(never|no|not|don.t|without|avoid|nor)([^A-Za-z]|$)'
# Case-insensitive: the commands and words a worker may not run, and the absolute paths.
WORKER_WORDS='git (apply|add|commit|checkout|restore|reset|stash|rm|mv|push)\b|set the variable|\b(rm|mv|cp|tee)\b|(^|[^=<>-])[0-9]?>>?[[:space:]]*[A-Za-z0-9_~/\\:.-]*[./\\][A-Za-z0-9_~/\\:.-]*|sed -i|(^|[[:space:]])patch[[:space:]]+-|\.patch([^A-Za-z]|$)|print\(|debugPrint|print the|\bprint\b|(^|[^A-Za-z])(p|task)?kill([^A-Za-z]|$)|[A-Za-z]:[/\\]|(^|[[:space:]])/tmp|(^|[^A-Za-z0-9])~/|\$HOME|\.\./'
# Case-insensitive: the Dart commands a worker may not run; the wording is the same as the other words.
WORKER_CMD='\bdart (run|format)\b'
# Case-sensitive: an upper-case variable set on a command line, or named after export or env. Case
# matters here: "export" as a noun in prose ("remove the export from") is followed by a lower-case word.
WORKER_VARS='(^|[^A-Za-z0-9_])[A-Z][A-Z0-9_]{2,}=[^[:space:]]|(^|[[:space:]])export [A-Z][A-Z0-9_]{2,}|[eE][nN][vV] [A-Z][A-Z0-9_]{2,}'

workers_check() { # workers_check <job> <brief>: one FAIL per numbered do: line that asks for a banned thing
  local job=$1 brief=$2 l n text masked hits off hit tok folder what read_line before label
  # grep -b counts bytes and ${var:off} counts characters in a UTF-8 locale; slice in bytes so both agree.
  local LC_ALL=C
  read_line=$(field "$brief" read)
  while IFS= read -r l; do
    n=${l%% *}
    text=${l#* }
    masked=$(printf '%s\n' "$text" | sed 's/`[^`]*`/ /g')
    hits=$({ grep -obiE "$WORKER_WORDS" <<< "$masked"; grep -obiE "$WORKER_CMD" <<< "$masked"
      grep -obE "$WORKER_VARS" <<< "$masked"; })
    while IFS=: read -r off hit; do
      [ -n "$hit" ] || continue
      before=${masked:0:off}
      before=${before//;/. }
      grep -qiE "$WORKER_NEG" <<< "${before##*. }" && continue
      if grep -qiE '^[^A-Za-z]*([A-Za-z]:[/\\]|/tmp|~/|\$HOME|\.\.)' <<< "$hit"; then
        read -r tok _ <<< "${masked:off}"
        folder=${tok%/*}
        [ -n "$folder" ] || folder=$tok
        grep -qF -- "$folder" <<< "$read_line" && continue
        what=$tok
      else
        what=${hit# }
        what=${what% }
      fi
      label=worker
      grep -qiE '^dart ' <<< "$hit" && label=worker-cmd
      fail "$label $job: do: line $n asks for $what: ${text:0:120}"
      break
    done <<< "$hits"
  done < <(grep -E '^[0-9]+ ' "$brief")
  return 0
}
