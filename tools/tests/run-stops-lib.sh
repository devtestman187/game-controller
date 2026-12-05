# The shared setup of the run-stops tests (run-stops-test.sh, run-stops-pause-test.sh, run-stops-hung-test.sh,
# run-stops-overcap-test.sh, run-stops-overcap2-test.sh): sourced, never run on its own. It is not named *-test.sh,
# so tools/selftest.sh does not run it.
#
# The fixture repo, stub worker and stub tools are those of run-wave-test.sh; RUN_LIMIT_UNIT_S=1 makes a
# "minute" a second. Brief lines the stub worker reads: stub-sleep: <s>, stub-rc: <n>, stub-write: <path>
# (a file it leaves in the tree, as flash.sh would apply a finished job), stub-outside: yes (result 4 with the
# generated churn block and a kept worktree, as flash.sh prints it).
# A caller gets: fixture, brief, waves, row, run_jobs, logged, done_has, last_line, report, finish, and the
# variables loc, tmp, out, rc, batch, repo, work.
set -u
# The caller's run settings must not reach the runner (RUN_PAUSE_AFTER_WAVE leaked into two tests, Nov 25).
for v in $(compgen -e | grep -E '^(RUN_|STUB_|BRIEF_CHECK|CHECK_|WAIT_)'); do unset "$v"; done
unset WORKER MAX_JOBS # the runner start line sets them (board3c s0)
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 2
loc=$(pwd)
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-stops-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
fails=0 cases=0
out="$tmp/out.txt" rc=0 batch="docs/briefs/fix" repo="" work=""
report() { cases=$((cases + 1)); if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails + 1)); sed 's/^/    | /' "$out"; fi; }
finish() { # the RESULT line and the exit code, as the last line of a test file
  if [ "$fails" -gt 0 ]; then echo "RESULT: FAILED: $fails of $cases case(s) failed"; exit 1; fi
  echo "RESULT: ok: $cases case(s) passed"
}
mkdir -p "$tmp/bin"
printf '#!/usr/bin/env bash\necho "$0 $*" >> "${STUB_TOOLS_LOG:-/dev/null}"\nexit 0\n' > "$tmp/bin/flutter"
cp "$tmp/bin/flutter" "$tmp/bin/dart"
real_sleep=$(command -v sleep)
printf '#!/usr/bin/env bash\ncase "${1:-}" in 25) exec "%s" 1 ;; *) exec "%s" "$@" ;; esac\n' "$real_sleep" "$real_sleep" > "$tmp/bin/sleep"
chmod +x "$tmp/bin/"*
cat > "$tmp/flash-stub.sh" <<'EOS'
#!/usr/bin/env bash
echo flash >> "$STUB_MARK"
if [ "${1:-}" = "--preflight" ]; then echo "preflight ok (stub)"; exit 0; fi
brief=${2:-}
f() { sed -n "s/^$1: *//p" "$brief" | head -n 1; }
nap=$(f stub-sleep); swt=$(f stub-worktree); [ -n "$swt" ] && echo "---- flash: job worktree $swt"
std=$(f stub-touch)
if [ "$(f stub-stdin)" = yes ]; then IFS= read -r line; echo "stdin:${line:-EOF}" >> "$STUB_STDIN_OUT"; fi
if [ -n "$nap" ]; then
  if [ -n "$std" ]; then for _ in $(seq "$nap"); do echo x > "$std/f"; sleep 1; done; else sleep "$nap"; fi
fi
wf=$(f stub-wait-for); if [ -n "$wf" ]; then for _ in $(seq 100); do [ -e "$wf" ] && break; sleep 0.1; done; fi
w=$(f stub-write); [ -n "$w" ] && { mkdir -p "$(dirname "$w")"; printf '%s\n' "${STUB_CONTENT:-job}" >> "$w"; }
rep=$(f report)
[ "$(f stub-noreport)" = yes ] || { mkdir -p "$(dirname "$rep")" && printf '## Summary\n\nstub report\n' > "$rep"; }
code=$(f stub-rc); code=${code:-0}
if [ "$(f stub-kept)" = yes ]; then echo "---- flash: apply: no (head-to-head arm): changes NOT applied here; the worktree is kept: $STUB_TREE"; fi
if [ "$(f stub-outside)" = yes ]; then
  echo "---- flash: CHANGED FILES OUTSIDE --allow (src/app.dart tv_test_app/windows/flutter/generated_plugins.cmake):"
  echo "  tv_test_app/windows/flutter/generated_plugins.cmake"
  echo "---- flash: changes NOT applied here; the worktree is kept: $STUB_TREE"
  echo "---- flash: result 4"; code=4
fi
exit "$code"
EOS
chmod +x "$tmp/flash-stub.sh"
export FLASH_CMD="$tmp/flash-stub.sh"
stubs() {
  cat > "$repo/tools/check.sh" <<'EOS'
#!/usr/bin/env bash
echo "check $* (stub)" >> "${STUB_TOOLS_LOG:-/dev/null}"
if grep -qs BROKEN src/app.dart; then echo "FAIL format"; exit 1; fi
if [ -e src/parked.txt ]; then echo "FAIL tests: parked job file in the tree"; exit 1; fi
echo "check ok (stub)"
EOS
  printf '#!/usr/bin/env bash\necho "RESULT: ok: nothing to report (stub)"\n' > "$repo/tools/review.sh"
  printf '#!/usr/bin/env bash\ngit add -A && git commit -q -m "job: $(basename "$1" .md)" && echo "Committed: stub"\n' > "$repo/tools/commit-job.sh"
  cat > "$repo/tools/commit-record.sh" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "${STUB_RECORD_ARGS:-/dev/null}"
[ "${STUB_RECORD_FAIL:-}" = 1 ] && { echo "commit-record: stub refusal" >&2; exit 2; }
git add -f -- "$@" && git commit -q -m "batch records (stub)" -- "$@"
EOF
  printf '#!/usr/bin/env bash\nprintf "STOP (stub)\\ncause: %%s\\n" "${3:-}" > "${1%%/}/STOP.md"\necho "RESULT: ok: STOP.md written (stub)"\n' > "$repo/tools/run-stop.sh"
  chmod +x "$repo"/tools/*.sh
}
template="$tmp/template/repo"
repo="$template"
mkdir -p "$repo/tools" "$repo/src" "$repo/$batch" "$repo/.dart_tool" "$repo/tv_test_app/windows/flutter"
cp "$loc"/tools/run-jobs.sh "$loc"/tools/run-steps.sh "$loc"/tools/run-review.sh "$loc"/tools/churn.sh \
  "$loc"/tools/run-limits.sh "$loc"/tools/run-wave.sh "$loc"/tools/run-guard.sh "$loc"/tools/proc-lib.sh "$repo/tools/"
for opt in run-capcheck.sh; do [ -f "$loc/tools/$opt" ] && cp "$loc/tools/$opt" "$repo/tools/"; done
stubs
printf 'base\n' > "$repo/src/app.dart"
printf 'base\n' > "$repo/tv_test_app/windows/flutter/generated_plugins.cmake"
printf '{}\n' > "$repo/.dart_tool/package_config.json"
git -C "$repo" init -q && git -C "$repo" config core.autocrlf false && git -C "$repo" config user.email t && git -C "$repo" config user.name t
git -C "$repo" add -A && git -C "$repo" commit -q -m base || exit 2
fixture() { # fixture <case>: a copy of the template with default knobs
  local base="$tmp/$1"
  repo="$base/repo" work="$base/work"; mkdir -p "$base" "$work"; cp -r "$template" "$repo" || exit 2
  export STUB_MARK="$base/flash-ran" STUB_TOOLS_LOG="$base/tools.log" STUB_TREE="$base/tree" PREFLIGHT_SKIP=1
  export FLASH_USAGE_LOG="$base/usage.tsv" RUN_LIMIT_UNIT_S=1 RUN_POLL_S=1 NO_PUSH=1
  : > "$FLASH_USAGE_LOG"
}
brief() { # brief <job> [extra lines...]: allow src/app.dart, report <job>-report.md
  local j=$1; shift
  { printf 'allow: src/app.dart · %s/%s-report.md\nreport: %s/%s-report.md\ncheck: format analyze\nexpected-min: 20\n' "$batch" "$j" "$batch" "$j"; printf '%s\n' "$@"; } > "$repo/$batch/$j.md"
}
waves() { printf '%s\n' "$@" > "$repo/$batch/waves.txt"; git -C "$repo" add -A && git -C "$repo" commit -q -m briefs; }
row() { printf 'job\t0\t%s\t%s\t0\t0\t0\t0\t0\t%s/%s.md\n' "$2" "$3" "$batch" "$1" >> "$FLASH_USAGE_LOG"; } # row <job> <turns> <seconds>
run_jobs() { rc=0; ( cd "$repo" && PATH="$tmp/bin:$PATH" RUN_WORK="$work" timeout -k 5 60 bash tools/run-jobs.sh "$batch" --no-review "$@" ) > "$out" 2>&1 || rc=$?; }
logged() { grep -qF "$1" "$repo/$batch/run.log" 2>/dev/null; }
done_has() { grep -q "^$1 " "$repo/$batch/done.txt" 2>/dev/null; }
last_line() { tail -n 1 "$out"; }
