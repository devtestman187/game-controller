#!/usr/bin/env bash
# Shared fixture, stubs and helpers for the wave tests of the runner: run-wave-test.sh sources this
# file. It is sourced, never run, and calls no exit. The script sets $tmp and $loc, sources this file,
# calls wave_init and build_template (once), and every case copies that one template repo into a
# fresh folder. The stubs fake flutter, dart, sleep, the worker FLASH_CMD names, tools/check.sh,
# review.sh, commit-job.sh and run-stop.sh, so no worker, test suite or check runs.

pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }
report() { # report <case> <0 passed | 1 failed>: on a failure, show what the runner printed
  cases=$((cases + 1))
  if [ "$2" = 0 ]; then pass "$1"; else fail "$1"; sed 's/^/    | /' "$out"; fi
}

# wave_init: the counters, the batch, the stand-in tools on PATH and the stub worker FLASH_CMD names
wave_init() {
  fails=0
  cases=0
  out="$tmp/out.txt"
  rc=0
  batch="docs/briefs/fix" # relative: the runner's paths must be repo paths for git
  repo=""
  work=""
  template_repo="$tmp/template/repo"
  mkdir -p "$tmp/bin"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$tmp/bin/flutter"
  # The fixture's .dart_tool/package_config.json is a stub, so the real dart refuses to run inside it: the
  # refusals reader runs from this repo's copy, every other dart call is the stub's exit 0.
  real_dart=$(command -v dart)
  cat > "$tmp/bin/dart" <<EOF
#!/usr/bin/env bash
case "\${1:-}" in
  *tools/refusals.dart) shift; exec "$real_dart" "$loc/tools/refusals.dart" "\$@" ;;
  *) exit 0 ;;
esac
EOF
  real_sleep=$(command -v sleep)
  # The runner's one 25 s wait between the starts of a wave's jobs: 1 s is enough here, and every
  # other sleep (RUN_POLL_S=1) is the caller's own.
  cat > "$tmp/bin/sleep" <<EOF
#!/usr/bin/env bash
case "\${1:-}" in 25) exec "$real_sleep" 1 ;; *) exec "$real_sleep" "\$@" ;; esac
EOF
  chmod +x "$tmp/bin/flutter" "$tmp/bin/dart" "$tmp/bin/sleep"
  # The stub worker FLASH_CMD names: it marks the call, answers the preflight, sleeps (a brief's
  # `stub-sleep:` seconds, else STUB_SLEEP_S), then writes the report its brief's report: line names
  # and ends with its result: a brief's `stub-rc:` line, else STUB_RC.
  # Test-only brief lines: stub-rc: (the result), leftover: (a file with a debug line), churn-outside: (a generated file
  # outside the list, with a kept worktree), refuse: (the one command the stand-in worker was refused).
  cat > "$tmp/flash-stub.sh" <<'EOF'
#!/usr/bin/env bash
echo flash >> "$STUB_MARK"
if [ "${1:-}" = "--preflight" ]; then echo "preflight ok (stub)"; exit 0; fi
brief=${2:-}
nap=$(sed -n 's/^stub-sleep: *//p' "$brief" | head -n 1)
[ -n "$nap" ] || nap=${STUB_SLEEP_S:-}
[ -n "$nap" ] && sleep "$nap"
rep=$(sed -n 's/^report: *//p' "$brief")
mkdir -p "$(dirname "$rep")" && printf '## Summary\n\nstub report\n' > "$rep"
name=$(basename "$brief" .md)
rc=$(sed -n 's/^stub-rc: *//p' "$brief" | head -n 1)
rc=${rc:-${STUB_RC:-0}}
left=$(sed -n 's/^leftover: *//p' "$brief" | head -n 1)
[ -n "$left" ] && { mkdir -p "$(dirname "$left")"; printf 'void f() {} // debug\n' > "$left"; }
churn=$(sed -n 's/^churn-outside: *//p' "$brief" | head -n 1)
if [ -n "$churn" ]; then
  tree="$STUB_MARK.tree-$name"
  mkdir -p "$tree/$(dirname "$rep")" && cp "$rep" "$tree/$rep"
  printf 'CHANGED FILES OUTSIDE its allow: list\n  %s\n---- flash: the worktree is kept: %s\n' "$churn" "$tree"
fi
cmd=$(sed -n 's/^refuse: *//p' "$brief" | head -n 1)
case $name in *-review) cmd=${STUB_REVIEW_REFUSE:-} ;; esac
wlog="$(dirname "$STUB_MARK")/wlogs/$name.log"
mkdir -p "$(dirname "$wlog")"
den=""
[ -n "$cmd" ] && den="{\"tool_name\": \"Bash\", \"tool_input\": {\"command\": \"$cmd\"}}"
printf '{"type": "result", "num_turns": 40, "duration_ms": 60000, "permission_denials": [%s]}\n' "$den" > "$wlog"
echo "---- flash: worker exit $rc, model m, log $wlog"
exit "$rc"
EOF
  chmod +x "$tmp/flash-stub.sh"
  FLASH_CMD="$tmp/flash-stub.sh"
  export FLASH_CMD
}

stubs() { # stubs: the four tool stubs the case's repo runs instead of the real ones
  cat > "$repo/tools/check.sh" <<'EOF'
#!/usr/bin/env bash
echo "check ok (stub)"
EOF
  cat > "$repo/tools/review.sh" <<'EOF'
#!/usr/bin/env bash
echo "RESULT: ok: nothing to report (stub)"
EOF
  cat > "$repo/tools/commit-job.sh" <<'EOF'
#!/usr/bin/env bash
git add -A && git commit -q -m "job: $(basename "$1" .md)" && echo "Committed: stub"
EOF
  cat > "$repo/tools/commit-record.sh" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "${STUB_RECORD_ARGS:-/dev/null}"
[ "${STUB_RECORD_FAIL:-}" = 1 ] && { echo "commit-record: stub refusal" >&2; exit 2; }
git add -f -- "$@" && git commit -q -m "batch records (stub)" -- "$@"
EOF
  cat > "$repo/tools/run-stop.sh" <<'EOF'
#!/usr/bin/env bash
printf 'STOP (stub)\ncause: %s\n' "${3:-}" > "${1%/}/STOP.md"
echo "RESULT: ok: STOP.md written (stub)"
EOF
  chmod +x "$repo"/tools/*.sh
}

build_template() { # build_template: the fixture repo, built once; fixture copies it for each case
  repo="$template_repo"
  mkdir -p "$repo/tools" "$repo/src" "$repo/$batch" "$repo/.dart_tool"
  cp "$loc/tools/run-jobs.sh" "$loc/tools/run-steps.sh" "$loc/tools/run-review.sh" \
    "$loc/tools/churn.sh" "$loc/tools/run-limits.sh" "$loc/tools/run-wave.sh" "$loc/tools/debug-leftovers.sh" \
    "$repo/tools/"
  # tools/run-refusals.sh is added by g2a: a tree without it skips this copy
  if [ -f "$loc/tools/run-refusals.sh" ]; then cp "$loc/tools/run-refusals.sh" "$repo/tools/"; fi
  cp "$loc"/tools/refusals*.dart "$repo/tools/"
  mkdir -p "$repo/docs/briefs/templates" && cp "$loc/docs/briefs/templates/run-review.md" "$repo/docs/briefs/templates/"
  stubs
  printf 'base\n' > "$repo/src/app.dart"
  printf '{}\n' > "$repo/.dart_tool/package_config.json"
  printf 'allow: src/app.dart · %s/runjob-report.md\nreport: %s/runjob-report.md\n' \
    "$batch" "$batch" > "$repo/$batch/runjob.md"
  printf 'runjob\n' > "$repo/$batch/waves.txt"
  git -C "$repo" init -q
  git -C "$repo" config user.email t@example.com
  git -C "$repo" config user.name t
  git -C "$repo" add -A
  git -C "$repo" commit -q -m base || return 2
}

fixture() { # fixture <case>: a copy of the template repo with its own batch and work folder, default knobs
  local base="$tmp/$1"
  repo="$base/repo" work="$base/work"
  mkdir -p "$base" "$work"
  cp -r "$template_repo" "$repo" || exit 2
  STUB_MARK="$base/flash-ran" STUB_SLEEP_S="" STUB_RC="" STUB_REVIEW_REFUSE="" PREFLIGHT_SKIP=1 RUN_MAX_MIN=
  FLASH_USAGE_LOG="$tmp/no-usage.tsv" # no real usage log reaches the turn counts
  RUN_LIMIT_UNIT_S=1 RUN_POLL_S=1 NO_PUSH=1
  export STUB_MARK STUB_SLEEP_S STUB_RC STUB_REVIEW_REFUSE PREFLIGHT_SKIP RUN_MAX_MIN
  export FLASH_USAGE_LOG RUN_LIMIT_UNIT_S RUN_POLL_S NO_PUSH
}

run_jobs() { # run_jobs [args]: the runner from the repo root, FLASH_CMD's stub worker; sets rc
  # One call is capped at RUN_TEST_CALL_CAP_S seconds (default 60, like run-stops-lib.sh and run-wire-lib.sh): a busy
  # machine can take over 30 s for one call.
  rc=0
  ( cd "$repo" && PATH="$tmp/bin:$PATH" RUN_WORK="$work" \
    timeout -k 5 "${RUN_TEST_CALL_CAP_S:-60}" bash tools/run-jobs.sh "$batch" "$@" ) > "$out" 2>&1 || rc=$?
}
logged() { grep -qF "$1" "$repo/$batch/run.log" 2>/dev/null; } # logged <text>: run.log has it
last_line() { tail -n 1 "$out"; }
done_has() { grep -q "^$1 " "$repo/$batch/done.txt" 2>/dev/null; } # done_has <job>: done.txt lists it
usage_row() { # usage_row <turns> <minutes>: one flash usage row for the job's brief
  printf 'job\tbrief\t%s\t%s\t0\t0\t0\t0\t0\t%s\n' "$1" "$(( ${2:-1} * 60 ))" "$batch/runjob.md" > "$tmp/usage.tsv"
  FLASH_USAGE_LOG="$tmp/usage.tsv"
  export FLASH_USAGE_LOG
}
