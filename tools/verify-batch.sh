#!/usr/bin/env bash
# Mechanical checks of a finished batch, run by thumb-haiku or thumb-verify so main need not redo them.
#
#   tools/verify-batch.sh <batch-dir> <base>..<tip> [--repo <dir>] [--tracker-dir <dir>]
#                         [--claim B-nnn=Status]... [--no-tracker]
#
# <batch-dir>      docs/briefs/<milestone>/<batch> (relative to the repo)
# <base>..<tip>    the batch's commit range (git rev-list syntax, both ends required)
# --repo           repository to check (default: this script's repository)
# --tracker-dir    folder of exported tracker rows (one B-nnn.json each, from ArtifactData list; see
#                  docs/flash-digest.md "Tracker"); needs at least one --claim
# --claim          what the driver says: row B-nnn has status Status (repeatable)
# --no-tracker     skip the tracker check (offline); the same happens when no --tracker-dir is given
#
# Checks (one line each: OK|FAIL|SKIP <name>: detail):
#   commits   the range has commits and every author and committer is devtestman187's noreply identity
#   runlog    the batch's run.log last "full check:" line says "All checks passed"
#   report    the batch has REPORT.md (the driver's full report; the hand-back to main is only the
#             fixed template, see docs/driver-kit.md section 12)
#   tree      git status shows nothing but known churn (tools/churn.sh CHURN_REGEX), tracked or untracked
#   tracker   every --claim row exists in --tracker-dir with that status
#   musts     the batch REVIEW.md: every finding line starting `must` (`- **must** ...`, `3. must: ...`) must say
#             fixed, closed or answered (any case) on the same line; otherwise FAIL with the count and the
#             REVIEW.md line numbers (board3m left 3 open musts, Nov 27). No REVIEW.md is a SKIP.
#   status    <milestone>/STATUS.md has a block (lines from the first one naming the batch to the next
#             blank line) that names the tip commit (8-character prefix); when the tip itself edits
#             STATUS.md it cannot name itself, so its parent counts
#   refusals  (FAIL when run.log has `refusals guard: MISSING`; else only when run.log has the line
#             `refusals guard: park`, else SKIP) <batch>/REFUSALS.md exists, has a row for every job of done.txt
#             (first field of each line, `proof` lines too), counts the LAST row of each job (an earlier STOP row
#             hidden by a later one is printed as `superseded STOP: <name>`), no UNKNOWN row (a preflight row is a
#             note; a `killed` row needs an owner line), and a line starting `owner:`
#             naming the job in REVIEW.md or REPORT.md for every row with a stop count above 0 and every `killed` row
#   handcommit (same guard) a commit of the range that changes a .dart file under lib/ or test/ (any package) or a
#             .sh/.dart file under tools/ has its full or 8-character sha in done.txt, or an `owner:` line in REPORT.md
#             or REVIEW.md that holds the 8-character sha; otherwise FAIL (a driver never commits a job by hand)
# The report check is forward-only: batches before Nov 24 (pilot1-tune) have no REPORT.md and FAIL it.
# The last line is RESULT: PASS or RESULT: FAIL.
# Exit codes: 0 PASS (SKIP lines allowed) · 1 FAIL · 2 bad use.
set -u
here="$(cd "$(dirname "$0")/.." && pwd)"
repo="$here"; batch=""; range=""; tdir=""; skip_tracker=0; claims=()
while [ $# -gt 0 ]; do
  case "$1" in
    --repo) repo="${2:-}"; shift 2 || exit 2 ;;
    --tracker-dir) tdir="${2:-}"; shift 2 || exit 2 ;;
    --claim) claims+=("${2:-}"); shift 2 || exit 2 ;;
    --no-tracker) skip_tracker=1; shift ;;
    -*) echo "verify-batch: unknown option $1" >&2; exit 2 ;;
    *) if [ -z "$batch" ]; then batch="$1"; elif [ -z "$range" ]; then range="$1"; else exit 2; fi; shift ;;
  esac
done
case "$range" in *..*) ;; *) echo "usage: tools/verify-batch.sh <batch-dir> <base>..<tip> [options]" >&2; exit 2 ;; esac
[ -n "$batch" ] && [ -d "$repo" ] || { echo "verify-batch: bad batch or repo" >&2; exit 2; }
cd "$repo" || exit 2
[ -d "$batch" ] || { echo "verify-batch: no folder $batch" >&2; exit 2; }
tip="${range#*..}"
git rev-parse --verify -q "${range%%..*}^{commit}" > /dev/null && git rev-parse --verify -q "$tip^{commit}" > /dev/null \
  || { echo "verify-batch: bad range $range" >&2; exit 2; }
tipsha="$(git rev-parse "$tip")"
# Machine-wide heavy-step lock (L26, m17 two lines).
if [ -f "$here/tools/machine-lock.sh" ]; then . "$here/tools/machine-lock.sh"; machine_lock verify-batch.sh || exit 1; fi
fail=0
say() { echo "$1 $2: $3"; [ "$1" != FAIL ] || fail=1; }

# commits
want="347253452+devtestman187@users.noreply.github.com"
n="$(git rev-list --count "$range")"
bad="$(git log --format='%h %ae %ce' "$range" | awk -v w="$want" '$2 != w || $3 != w { print $1 }' | tr '\n' ' ')"
if [ "$n" = 0 ]; then say FAIL commits "no commits in $range"
elif [ -n "$bad" ]; then say FAIL commits "$n commits, wrong identity on: $bad"
else say OK commits "$n commits, identity devtestman187 noreply"; fi

# runlog
last="$(grep 'full check:' "$batch/run.log" 2> /dev/null | tail -n 1)"
if [ -z "$last" ]; then say FAIL runlog "no 'full check:' line in $batch/run.log"
elif printf '%s' "$last" | grep -q 'All checks passed'; then say OK runlog "$last"
else say FAIL runlog "last full check line: $last"; fi

# report
if [ -s "$batch/REPORT.md" ]; then say OK report "$batch/REPORT.md present"; else say FAIL report "missing or empty $batch/REPORT.md"; fi

# tree
. "$here/tools/churn.sh"
dirty="$(git status --porcelain | cut -c4- | tr -d '"' | grep -Ev "$CHURN_REGEX" | grep -Ev '^(tv_test_app/windows/flutter/|site/shots/|docs/design/)' | head -n 8 | tr '\n' ' ')"
if [ -n "$dirty" ]; then say FAIL tree "not churn: $dirty"; else say OK tree "clean except known churn"; fi

# tracker
if [ "$skip_tracker" = 1 ] || [ -z "$tdir" ]; then say SKIP tracker "offline or no --tracker-dir"
elif [ "${#claims[@]}" = 0 ]; then say FAIL tracker "--tracker-dir given but no --claim"
else
  tb=""
  for c in "${claims[@]}"; do
    id="${c%%=*}"; st="${c#*=}"
    f="$tdir/$id.json"
    if [ ! -f "$f" ]; then tb="$tb $id(missing)"; continue; fi
    got="$(python -I -c 'import json,sys; print(json.load(open(sys.argv[1], encoding="utf-8")).get("status",""))' "$f" 2> /dev/null)"
    [ "$got" = "$st" ] || tb="$tb $id(row: ${got:-?}, claimed: $st)"
  done
  if [ -n "$tb" ]; then say FAIL tracker "mismatch:$tb"; else say OK tracker "${#claims[@]} rows match the claims"; fi
fi

# musts: closed words count only as whole words, and a negated one ("not fixed", "unfixed") is blanked first
if [ ! -f "$batch/REVIEW.md" ]; then say SKIP musts "no $batch/REVIEW.md"
else
  # grep -w also closes on "x-fixed"; accepted.
  # neg: a negation word, contracted with or without the apostrophe (isnt, don't, wont)
  neg='(not|never|un|cannot|(is|was|wo|ca|has|are|does|do)n.?t)'
  # closed: the words that close a must finding
  closed='fixed|closed|answered'
  om="$(grep -n -i -E '^[[:space:]]*([-*]|[0-9]+[.)])?[[:space:]]*(\*\*must\*\*|must:)' "$batch/REVIEW.md" | sed -E "s/(^|[^[:alnum:]])${neg}[[:space:]-]*(((yet|been|be)[[:space:]-]+)*)(${closed})//Ig" | grep -v -w -i -E "$closed" | cut -d: -f1 | tr '
' ' ')"
  if [ -n "$om" ]; then say FAIL musts "$(echo $om | wc -w | tr -d ' ') open must finding(s) in $batch/REVIEW.md at line(s): $om"
  else say OK musts "no open must finding"; fi
fi

# status
sf="$(dirname "$batch")/STATUS.md"
name="$(basename "$batch")"
keys="$(printf '%s' "$tipsha" | cut -c1-8)"
if git diff-tree --no-commit-id --name-only -r "$tipsha" | grep -qxF "$sf"; then keys="$keys $(git rev-parse --short=8 "$tipsha^")"; fi
if [ ! -f "$sf" ]; then say FAIL status "no $sf"
else
  block="$(awk -v n="$name" 'found && /^[[:space:]]*$/ { exit } index($0, n) { found = 1 } found { print }' "$sf")"
  if [ -z "$block" ]; then say FAIL status "no block naming $name in $sf"
  else
    hit=""
    for k in $keys; do printf '%s' "$block" | grep -q "$k" && hit="$k"; done
    if [ -n "$hit" ]; then say OK status "block names $hit"; else say FAIL status "block for $name does not name tip $keys"; fi
  fi
fi

# refusals and handcommit (guards1 g2): only for a batch whose run.log says the runner's refusals guard ran
guard=0
grep -q 'refusals guard: park' "$batch/run.log" 2> /dev/null && guard=1
owners="$(cat "$batch/REVIEW.md" "$batch/REPORT.md" 2> /dev/null | grep '^owner:')"
if grep -q 'refusals guard: MISSING' "$batch/run.log" 2> /dev/null; then
  say FAIL refusals "run.log has refusals guard: MISSING"
elif [ "$guard" = 0 ]; then say SKIP refusals "no 'refusals guard: park' line in $batch/run.log"
elif [ ! -f "$batch/REFUSALS.md" ]; then say FAIL refusals "missing $batch/REFUSALS.md"
else
  # rows: job, kind, total and stop, tab separated (the header and the separator row are not rows).
  # A row is read by its cell count: 5 cells (job, kind, total, counted, stop) or 6 cells (job, kind, worker log,
  # total, counted, stop); the worker log cell is never printed. Any other count is skipped.
  rows="$(awk -F'|' '/^\|/ { n = NF - 2; if (n != 5 && n != 6) next; for (i = 2; i < NF; i++) gsub(/^ +| +$/, "", $i); if ($2 != "job" && $2 !~ /^-/) { if (n == 5) print $2 "\t" $3 "\t" $4 "\t" $6; else print $2 "\t" $3 "\t" $5 "\t" $7 } }' "$batch/REFUSALS.md")"
  # only the last row of a job counts (rows are appended in run order)
  last="$(printf '%s\n' "$rows" | awk -F'\t' '{ row[$1] = $0 } END { for (j in row) print row[j] }' | sort)"
  # a job whose earlier row is a STOP and whose last row is not: printed, not a FAIL
  superseded="$(printf '%s\n' "$rows" | awk -F'\t' '
    { s = ($4 ~ /^[0-9]+$/ && $4 > 0); if (s) hit[$1] = 1; cur[$1] = s }
    END { for (j in hit) if (!cur[j]) print j }' | sort -u)"
  for j in $superseded; do echo "superseded STOP: $j"; done
  donejobs="$(awk 'NF { print $1 }' "$batch/done.txt" 2> /dev/null | sort -u)"
  norow=""; for j in $donejobs; do printf '%s\n' "$last" | cut -f1 | grep -qxF "$j" || norow="$norow $j"; done
  unk="$(printf '%s\n' "$last" | awk -F'\t' '
    $4 == "UNKNOWN" && $2 != "killed" && $2 != "preflight" { print $1 }' | sort -u | tr '\n' ' ')"
  killed="$(printf '%s\n' "$last" | awk -F'\t' '$2 == "killed" { print $1 }' | sort -u | tr '\n' ' ')"
  nokill=""
  for j in $killed; do printf '%s\n' "$owners" | grep -qwF -- "$j" || nokill="$nokill $j"; done
  noowner=""
  for j in $(printf '%s\n' "$last" | awk -F'\t' '$4 ~ /^[0-9]+$/ && $4 > 0 { print $1 }' | sort -u); do
    printf '%s\n' "$owners" | grep -qwF -- "$j" || noowner="$noowner $j"
  done
  nrows="$(printf '%s\n' "$last" | grep -c .)"
  if [ -n "$norow" ]; then say FAIL refusals "no row for done job(s):${norow}"
  elif [ -n "$unk" ]; then say FAIL refusals "UNKNOWN row(s) for: ${unk% }"
  elif [ -n "$nokill" ]; then
    say FAIL refusals "killed row(s) with no owner: line in REVIEW.md or REPORT.md:${nokill}"
  elif [ -n "$noowner" ]; then say FAIL refusals "STOP row(s) with no owner: line in REVIEW.md or REPORT.md:${noowner}"
  else say OK refusals "$nrows row(s), none UNKNOWN (killed rows with an owner: line allowed), every STOP row has an owner: line"; fi
fi
# a guard that did not run (MISSING) is no reason to skip the hand-commit check: it runs and names the commits
if [ "$guard" = 0 ] && ! grep -q 'refusals guard: MISSING' "$batch/run.log" 2> /dev/null; then say SKIP handcommit "no 'refusals guard: park' line in $batch/run.log"
else
  # a commit that changes code (lib/ or test/ Dart in any package, or .sh/.dart under tools/) is a job's: its sha is in done.txt
  hand=""; ncode=0
  for c in $(git rev-list --reverse "$range"); do
    git diff-tree --no-commit-id --name-only -r "$c" | grep -qE '(^|/)(lib|test)/.*\.dart$|^tools/.*\.(sh|dart)$' || continue
    ncode=$((ncode + 1))
    s8="$(printf '%s' "$c" | cut -c1-8)"
    grep -qF "$s8" "$batch/done.txt" 2> /dev/null && continue
    printf '%s\n' "$owners" | grep -qF "$s8" || hand="$hand $s8"
  done
  if [ -n "$hand" ]; then say FAIL handcommit "commit(s) change code and are not in done.txt:${hand}"
  else say OK handcommit "$ncode commit(s); every code change is in done.txt or has an owner: line"; fi
fi

if [ "$fail" = 0 ]; then echo "RESULT: PASS"; exit 0; fi
echo "RESULT: FAIL"; exit 1
