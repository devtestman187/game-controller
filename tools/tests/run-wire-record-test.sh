#!/usr/bin/env bash
# Tests the runner's record commits and push switches (tools/run-jobs.sh), m17 rec1 c3: every record
# commit goes through tools/commit-record.sh, and a refused one stops the run (STOPPED, no retry); the
# job and extras commits are the runner's own; a push happens only with RUN_PUSH=1 and never with NO_PUSH=1;
# save_extras commits only the always-fine files (SAFE_OUTSIDE). It is a second file, not part of
# run-wire-test.sh, so each file stays short and under its own time.
#
#   bash tools/tests/run-wire-record-test.sh
#
# The fixture is run-wire-lib.sh's: the stubs stand in for the worker, the suites and commit-job.sh;
# only the two cases that copy the real tools/commit-record.sh into the case's repo use it. Prints
# PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u
for v in $(compgen -e | grep -E "^RUN_"); do unset "$v"; done # the caller's RUN_* settings
unset RUN_CHECK_MAX_MIN RUN_REVIEW_MAX_MIN RUN_POLL_S RUN_LIMIT_UNIT_S RUN_JOB_FACTOR_PCT \
  RUN_EXPECT_DEFAULT_MIN RUN_TURN_CAP RUN_BASE_CHECK_MAX_MIN BRIEF_CHECK_SKIP BRIEF_CHECK_CMD
unset WORKER MAX_JOBS
cd "$(dirname "$0")/../.." || exit 2
loc=$(pwd)
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-wire-record-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
source "$loc/tools/tests/run-wire-lib.sh"
wire_init
batch="docs/briefs/m17/wire" # the real commit-record.sh takes only docs/briefs/m17/<batch>/ paths
run_wire_template || exit 2

# bare_origin: the case's repo gets a bare origin that holds its branch; sets origin and branch
bare_origin() {
  origin="$(dirname "$repo")/origin.git"
  git init -q --bare "$origin"
  branch=$(git -C "$repo" rev-parse --abbrev-ref HEAD)
  git -C "$repo" remote add origin "$origin"
  git -C "$repo" push -q origin "HEAD:refs/heads/$branch"
}
origin_sha() { git -C "$origin" rev-parse "refs/heads/$branch"; }

# 1. The default run (no RUN_PUSH, no NO_PUSH): the job commit gets no --push and origin does not move.
fixture default
NO_PUSH= RUN_PUSH=
bare_origin
before=$(origin_sha)
run_jobs --no-review
if [ "$rc" = 0 ] && [ -f "$STUB_COMMIT_ARGS" ] && ! grep -q -- --push "$STUB_COMMIT_ARGS" &&
  [ "$(origin_sha)" = "$before" ]; then r=0; else r=1; fi
report "the default run commits the job without --push and leaves origin unchanged (exit 0)" "$r"

# 2. RUN_PUSH=1: the job commit gets --push and origin moves.
fixture push
NO_PUSH= RUN_PUSH=1
bare_origin
before=$(origin_sha)
run_jobs --no-review
# Records are never pushed, so origin's tip is exactly the job commit (the old runner also pushed its record commits,
# under their own subjects).
if [ "$rc" = 0 ] && grep -q -- --push "$STUB_COMMIT_ARGS" && [ "$(origin_sha)" != "$before" ] &&
  [ "$(origin_sha)" = "$(git -C "$repo" log -1 --format=%H --grep='^job: ')" ]; then r=0; else r=1; fi
report "RUN_PUSH=1 passes --push to the job commit and origin moves (exit 0)" "$r"

# 3. RUN_PUSH=1 with NO_PUSH=1: NO_PUSH wins, so no --push and origin does not move.
fixture nopush
NO_PUSH=1 RUN_PUSH=1
bare_origin
before=$(origin_sha)
run_jobs --no-review
if [ "$rc" = 0 ] && ! grep -q -- --push "$STUB_COMMIT_ARGS" && [ "$(origin_sha)" = "$before" ]; then r=0; else r=1; fi
report "NO_PUSH=1 wins over RUN_PUSH=1: no --push and origin unchanged (exit 0)" "$r"

# 4. The real tools/commit-record.sh: the runner's record commits carry the batch's fixed message.
fixture realrecord
cp "$loc/tools/commit-record.sh" "$repo/tools/commit-record.sh" && chmod +x "$repo/tools/commit-record.sh"
run_jobs --no-review
if [ "$rc" = 0 ] && git -C "$repo" log --format=%s | grep -qx "m17 wire: batch records" &&
  git -C "$repo" cat-file -e "HEAD:$batch/run.log" 2>/dev/null; then r=0; else r=1; fi
report "the real commit-record.sh makes the record commits, subject m17 wire: batch records (exit 0)" "$r"

# 5. A refusing commit-record.sh: the run ends STOPPED with the stop text, exit 1, one call (no retry, no loop),
# and the job's own commit is still made.
fixture refuse
STUB_RECORD_FAIL=1
run_jobs --no-review
calls=$(grep -c '' "$STUB_RECORD_ARGS" 2>/dev/null)
if [ "$rc" = 1 ] && logged "STOPPED: record commit refused (see run-commit.log): tools/commit-record.sh" &&
  logged "RESULT: STOPPED: record commit refused (see run-commit.log): tools/commit-record.sh" &&
  [ "$calls" = 1 ] && grep -qF "stub refusal" "$work/run-commit.log" &&
  git -C "$repo" log --format=%s | grep -qx "job: runjob"; then r=0; else r=1; fi
report "a refused record commit stops the run with the stop text, one call, job commit kept (exit 1)" "$r"

# 6. save_extras (run-jobs.sh's function, copied out) refuses a path outside SAFE_OUTSIDE, names it, commits nothing.
ex="$tmp/extras"
mkdir -p "$ex/src"
git -C "$ex" init -q
git -C "$ex" config user.email t@example.com
git -C "$ex" config user.name t
printf 'base\n' > "$ex/src/base.txt"
git -C "$ex" add -A && git -C "$ex" commit -q -m base
sed -n '/^SAFE_OUTSIDE=/p;/^save_extras()/,/^}/p' "$loc/tools/run-jobs.sh" > "$tmp/extras-fn.sh"
printf 'changed\n' > "$ex/src/app.dart"
( cd "$ex" && stop() { echo "STOPPED: $1"; exit 1; } && . "$tmp/extras-fn.sh" && save_extras "outside" src/app.dart ) \
  > "$tmp/extras-out.txt" 2>&1
extras_rc=$?
if [ "$extras_rc" = 1 ] && grep -qF "STOPPED: save_extras refused src/app.dart" "$tmp/extras-out.txt" &&
  [ "$(git -C "$ex" rev-list --count HEAD)" = 1 ]; then r=0; else r=1; fi
out="$tmp/extras-out.txt"
report "save_extras refuses a path outside SAFE_OUTSIDE and names it (no commit)" "$r"

# 7. save_extras commits an always-fine file (analysis_options.yaml) with its message.
printf 'linter: {}\n' > "$ex/analysis_options.yaml"
( cd "$ex" && stop() { echo "STOPPED: $1"; exit 1; } && . "$tmp/extras-fn.sh" && save_extras "extras ok" analysis_options.yaml ) \
  > "$tmp/extras-out.txt" 2>&1
extras_rc=$?
if [ "$extras_rc" = 0 ] && [ "$(git -C "$ex" rev-list --count HEAD)" = 2 ] &&
  git -C "$ex" log -1 --format=%s | grep -qx "extras ok"; then r=0; else r=1; fi
report "save_extras commits an always-fine file with its message (exit 0)" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
