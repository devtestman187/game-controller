#!/usr/bin/env bash
# Sourced by tools/run-wave.sh (guards1 g2); not run on its own. The runner's use of tools/refusals.dart: each worker
# run's refused commands are read from the worker's own log, one row per run goes to $B/REFUSALS.md, and a job with a
# STOP refusal (or a result the reader cannot count: UNKNOWN) is parked like a failed job. There is no switch: no
# variable, flag or brief line turns the park off. A review's STOP is a finding and ends the run STOPPED at its end;
# a stop line noted after the last stop was written stops the next start, once, naming it (refusals_start);
# a debug leftover parks only the jobs whose own allow: holds its file. A killed row is written with UNKNOWN numbers
# and no refusal-stops line, since its refused commands were never read. REFUSALS.md holds job names only: no path,
# no log file name, no worktree name.
# It reads the runner's globals (B, WORK, LOGS, ok) and its note, finding, park and stop helpers.

refusal_worker_log() { # refusal_worker_log <wrapper-log>: the path after `log ` in the last `worker exit` line, or nothing
  sed -n 's/^---- flash: worker exit .*, log //p' "$1" 2> /dev/null | tail -n 1 | tr -d '\r'
}

refusal_tree() { # refusal_tree <worker-log>: the job's worktree, by flash.sh's rule (tools/flash.sh, the jobs_dir line)
  echo "${FLASH_WORKTREES:-$(dirname "$PWD")/$(basename "$PWD")-jobs}/$(basename "$1" .log)"
}

refusals_scan() { # refusals_scan <job> <wrapper-log> <kind: job|review|preflight>: one REFUSALS.md row, the notes; 1 on STOP or UNKNOWN
  local j=$1 kind=$3 wlog out res why="" total=UNKNOWN counted=UNKNOWN stops=UNKNOWN line f=$B/REFUSALS.md
  wlog=$(refusal_worker_log "$2")
  if [ -z "$wlog" ]; then
    why="no worker log line"
  else
    out=$(dart tools/refusals.dart "$wlog" --job "$j" --tree "$(refusal_tree "$wlog")" 2> /dev/null)
    res=$(tail -n 1 <<< "$out" | tr -d '\r')
    case $res in
      "refusals: UNKNOWN "*) why=${res#refusals: UNKNOWN } ;;
      "refusals: "*" stop "*" counted "*) read -r _ total _ stops _ counted <<< "$res" ;;
      *) why="the reader printed no result line" ;;
    esac
  fi
  [ -n "$why" ] && { total=UNKNOWN counted=UNKNOWN stops=UNKNOWN; }
  [ -f "$f" ] || printf '| job | kind | total | counted | stop |\n|---|---|---|---|---|\n' > "$f"
  printf '| %s | %s | %s | %s | %s |\n' "$j" "$kind" "$total" "$counted" "$stops" >> "$f"
  if [ -n "$why" ]; then
    note "REFUSAL UNKNOWN $j: $why"
    # flash.sh prints no worker log line for the preflight: its UNKNOWN is a note, or every run would end STOPPED
    [ "$kind" = preflight ] || echo "$j: $why" >> "$WORK/refusal-stops.txt"
    return 1
  fi
  while IFS= read -r line; do
    case $line in "$j STOP "*) line=${line#"$j STOP "}; note "REFUSAL STOP $j: $line"; echo "$j: $line" >> "$WORK/refusal-stops.txt" ;; esac
  done <<< "$out"
  [ "$counted" -gt 0 ] && note "refusals $j: counted $counted, stop $stops"
  [ "$stops" -eq 0 ]
}

refusals_park() { # refusals_park <job>: scan a finished job; a STOP or UNKNOWN parks it (0), else 1
  refusals_scan "$1" "$LOGS/flash-$1.log" job && return 1
  note "job $1 parked: refused commands (owner decision)"
  park "$1"
  return 0
}

refusals_review() { # refusals_review <review job> <wrapper-log>: a row; a STOP or UNKNOWN is a finding, nothing is parked
  local before=0
  [ -f "$WORK/refusal-stops.txt" ] && before=$(wc -l < "$WORK/refusal-stops.txt")
  refusals_scan "$1" "$2" review && return 0
  finding "refused commands in the review $1 (see $B/REFUSALS.md): $(tail -n +$((before + 1)) "$WORK/refusal-stops.txt" 2> /dev/null | tr '\n' ';')"
}

refusals_killed() { # refusals_killed <job> <why>: a job the limit or idleness killed: its killed row (UNKNOWN counts), its note;
  # no refusal-stops line (its refused commands were never read, so nothing names a stop)
  local j=$1 f=$B/REFUSALS.md
  [ -f "$f" ] || printf '| job | kind | total | counted | stop |\n|---|---|---|---|---|\n' > "$f"
  printf '| %s | killed | UNKNOWN | UNKNOWN | UNKNOWN |\n' "$j" >> "$f"
  note "REFUSAL UNKNOWN $j: killed: $2"
}

refusals_start() { # refusals_start: the start note (verify-batch reads it); a stop line no stop has named yet stops this start
  local untold
  untold=$(refusal_stop_text "$(($(cat "$WORK/refusal-told.txt" 2> /dev/null || echo 0) + 1))")
  note "refusals guard: park (guards1)"
  [ -z "$untold" ] || { refusal_told; stop "$untold (noted after the last stop was written)"; }
  rm -f "$WORK/refusal-stops.txt" "$WORK/refusal-told.txt"
}

refusal_stop_text() { # refusal_stop_text [first line]: what the owner must decide, from the stop lines on (all), cut at 600 characters
  local t
  t=$(tail -n "+${1:-1}" "$WORK/refusal-stops.txt" 2> /dev/null | awk 'NR > 1 { printf "; " } { printf "%s", $0 }')
  [ -n "$t" ] || return 0
  t="owner decision: refused commands: $t"
  printf '%s' "${t:0:600}"
}

refusal_told() { # refusal_told: every stop line so far is named in the stop being written; refusals_start skips them
  wc -l < "$WORK/refusal-stops.txt" > "$WORK/refusal-told.txt"
}

refusal_suffix() { # refusal_suffix: the stop text with a leading space, or nothing: for the end of a stop cause
  local t
  t=$(refusal_stop_text)
  [ -z "$t" ] || { refusal_told; printf ' %s' "$t"; }
}

refusals_end() { # refusals_end: at the end of a run, a stop line no stop has named yet ends it STOPPED, naming all stop lines
  [ -s "$WORK/refusal-stops.txt" ] || return 0
  refusal_told
  stop "$(refusal_stop_text)"
}

job_allows() { # job_allows <job> <file>: 0 when the job's own allow: names the file or a folder holding it
  local e
  while IFS= read -r e; do
    e=${e%/}
    [ -n "$e" ] || continue
    [ "$e" = "$2" ] && return 0
    case $2 in "$e"/*) return 0 ;; esac
  done < <(sed -n 's/^allow: *//p' "$B/$1.md" 2> /dev/null | tr -d '\r' | sed 's/ *· */\n/g')
  return 1
}

leftover_park() { # leftover_park <debug-leftovers output>: park the ok jobs whose own allow: holds a leftover file (0);
  # 1 when a leftover file is in no ok job's allow: (nothing is parked: the wave stops) or a leftover is still there after
  local files f j left=() keep=() hit
  files=$(sed -n 's/^FAIL leftover \([^:]*\):[0-9]*:.*/\1/p' <<< "$1" | sort -u)
  [ -n "$files" ] || return 1
  for f in $files; do
    hit=1
    for j in "${ok[@]}"; do job_allows "$j" "$f" && hit=0; done
    [ $hit -eq 0 ] || return 1
  done
  left=("${ok[@]}")
  for f in $files; do
    keep=()
    for j in "${left[@]}"; do
      if job_allows "$j" "$f"; then
        note "job $j parked: debug leftover in $f"
        park "$j"
      else keep+=("$j"); fi
    done
    left=("${keep[@]}")
  done
  ok=("${left[@]}")
  bash tools/debug-leftovers.sh > /dev/null 2>&1
}
