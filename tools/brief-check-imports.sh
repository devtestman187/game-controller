# Sourced by tools/brief-check.sh, not run on its own (k4, Dec 2): the `test-imports` FAIL, and (k5) the `dirty-target`
# WARN. A test file that the job
# allows (allow: or a NEW do: line) and that imports a lib file the job names in neither allow: nor read: is a test the
# job's own commit cannot run: the file it imports is not in the job's view. Only relative `.dart` imports and
# `package:party_host/` imports are checked; dart: and other packages are not. Uses fail, allow_covers, field and the
# per-job tmp files of brief-check.sh.

resolve() { # resolve <dir> <rel>: the path of <rel> from <dir>, with . and .. collapsed
  local part path="" rest="$1/$2"
  while [ -n "$rest" ]; do
    part=${rest%%/*}
    case $rest in */*) rest=${rest#*/} ;; *) rest="" ;; esac
    case $part in
      "" | .) ;;
      ..)
        case $path in
          */*) path=${path%/*} ;;
          *) path= ;;
        esac
        ;;
      *) path=${path:+$path/}$part ;;
    esac
  done
  printf '%s\n' "$path"
}

read_of() { # read_of <brief>: the read: items, one per line, a ( ) note and a :<from>-<to> range dropped
  field "$1" read | sed 's/ *· */\n/g' |
    sed -e 's/ *(.*$//' -e 's/:[0-9][0-9]*-[0-9][0-9]*$//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | awk 'NF'
}

imports_check() { # imports_check <job> <brief>: FAIL for a test file's import that is in neither allow: nor read:
  local j=$1 b=$2 f p path
  read_of "$b" > "$tmp/$j.read"
  grep -hE '_test\.dart$' "$tmp/$j.allow" "$tmp/$j.new" > "$tmp/$j.tests" 2> /dev/null
  while IFS= read -r f; do
    [ -f "$root/$f" ] || continue
    sed -n "s/^import '\([^']*\)'.*/\1/p" "$root/$f" > "$tmp/$j.imports"
    while IFS= read -r p; do
      case $p in
        package:party_host/*) path=$(resolve packages/party_host/lib "${p#package:party_host/}") ;;
        *:*) continue ;;
        *.dart) path=$(resolve "$(dirname "$f")" "$p") ;;
        *) continue ;;
      esac
      allow_covers "$j" "$path" && continue
      grep -qxF -- "$path" "$tmp/$j.read" && continue
      fail "test-imports $j: $f imports $path"
    done < "$tmp/$j.imports"
  done < "$tmp/$j.tests"
  return 0
}

dirty_check() { # dirty_check <job> <wave>: WARN for an allow: path this job shares with a job of an earlier wave,
  # unless its dirty: line names the path (the brief says the job edits that file on purpose); its report is no clash
  local j=$1 w=$2 path report i hit
  report=$(field "$B/$j.md" report)
  field "$B/$j.md" dirty | sed 's/ *· */\n/g' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | awk 'NF' > "$tmp/$j.dirty"
  while IFS= read -r path; do
    [ "$path" = "$report" ] && continue
    grep -qxF -- "$path" "$tmp/$j.dirty" && continue
    hit=0
    for i in "${!jobs[@]}"; do
      [ "${job_wave[$i]}" -lt "$w" ] || continue
      grep -qxF -- "$path" "$tmp/${jobs[$i]}.allow" && { hit=1; break; }
    done
    [ "$hit" = 1 ] && warn "dirty-target $j: $path"
  done < "$tmp/$j.allow"
  return 0
}
