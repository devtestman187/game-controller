# Shared setup for brief-check-workers-test.sh, brief-check-workers-paths-test.sh,
# brief-check-workers-real-test.sh and brief-check-workers-corpus-test.sh (sourced, not run
# on its own; it is not a *-test.sh). The caller has done `set -u` and cd'd to the repo root. Sets a tmp
# dir with an exit trap, the fails counter, and the helpers run_batch, case_ and real_.
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/brief-check-workers-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0
out="$tmp/out.txt"
batch="$tmp/batch"
run_batch() { # run_batch <job>: brief-check the batch in $batch, the result in rc and $out
  rc=0
  BRIEF_CHECK_ROOT="$tmp" BRIEF_CHECK_REF= bash tools/brief-check.sh "$batch" > "$out" 2>&1 || rc=$?
}
case_() { # case_ <name> <rc wanted> <text wanted or ""> <brief lines...>
  local name=$1 want=$2 text=$3 rc
  shift 3
  rm -rf "$batch"; mkdir -p "$batch"; echo j > "$batch/waves.txt"
  printf '%s\n' "job: j" "allow: a/b.dart" "$@" > "$batch/j.md"
  run_batch j
  if [ "$rc" = "$want" ] && { [ -z "$text" ] || grep -qF -- "$text" "$out"; }; then echo "PASS $name"; else echo "FAIL $name (rc $rc)"; sed 's/^/    | /' "$out"; fails=$((fails + 1)); fi
}
real_() { # real_ <job> <brief>: a real brief, copied as job <job>, must FAIL worker on its own rule
  rc=0
  rm -rf "$batch"; mkdir -p "$batch"; echo "$1" > "$batch/waves.txt"; cp "$2" "$batch/$1.md"
  run_batch "$1"
  if [ "$rc" = 1 ] && grep -qF "FAIL worker $1:" "$out"; then echo "PASS real $1"; else echo "FAIL real $1 (rc $rc)"; sed 's/^/    | /' "$out"; fails=$((fails + 1)); fi
}
