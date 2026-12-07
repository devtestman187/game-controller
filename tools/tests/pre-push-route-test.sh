#!/usr/bin/env bash
# Route test for the repo pre-push hook (ownerroute): which refs the hook lets through.
# Usage: bash tools/tests/pre-push-route-test.sh [path to the pre-push hook]   (default: the worktree's own hook)
# Temp repo only: no network, no real push. Privacy scan is stubbed (it has its own tests). Prints PASS/FAIL per case.
here="$(cd "$(dirname "$0")" && pwd)"
hook="${1:-$here/../githooks/pre-push}"
[ -f "$hook" ] || { echo "no hook at $hook" >&2; exit 2; }
for v in $(env | cut -d= -f1 | grep -E '^(CHECK_|MACHINE_LOCK_SKIP$)'); do unset "$v"; done
tmp="$(mktemp -d)" || exit 2; trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/hk"; cp "$hook" "$tmp/hk/pre-push"
printf '#!/usr/bin/env bash\ncat >/dev/null; exit 0\n' > "$tmp/hk/privacy-scan.sh"; chmod +x "$tmp/hk/privacy-scan.sh" "$tmp/hk/pre-push"
repo="$tmp/repo"; mkdir "$repo"; cd "$repo" || exit 2
mail="route-test""@""example.invalid"   # built from parts: no address-like text in the file
g() { git -c user.name=route-test -c "user.email=$mail" "$@"; }
g init -q . 2>/dev/null; git config core.autocrlf false
mkdir tools; printf '#!/usr/bin/env bash\nexit 0\n' > tools/check.sh; chmod +x tools/check.sh
g add --chmod=+x tools/check.sh; g commit -qm base; c0="$(git rev-parse HEAD)"
echo one > a.txt; g add a.txt; g commit -qm one; c1="$(git rev-parse HEAD)"
echo two > a.txt; g add a.txt; g commit -qm two; c2="$(git rev-parse HEAD)"
g checkout -q --detach "$c0"; echo side > side.txt; g add side.txt; g commit -qm side; cs="$(git rev-parse HEAD)"
git update-ref refs/remotes/origin/m17 "$c2"; git update-ref refs/remotes/origin/main "$c1"
zero=0000000000000000000000000000000000000000
mkdir -p .git/verify-pass
mark() { : > ".git/verify-pass/$1"; }
unmark() { rm -f ".git/verify-pass/$1"; }
g tag -a -m rel m17.6 "$c1"; tag1="$(git rev-parse refs/tags/m17.6)"   # annotated tag on origin/main's tip
g tag -a -m rel m17.7 "$c2"; tag2="$(git rev-parse refs/tags/m17.7)"   # annotated tag on a commit that is not main's tip
g tag -a -m rel foo "$c1"; tagf="$(git rev-parse refs/tags/foo)"
bad=0
# run <name> <want allow|refuse> <head sha> <stdin line>
run() {
  local name=$1 want=$2 head=$3 line=$4 got
  git checkout -q --detach "$head"
  printf '%s\n' "$line" | (bash "$tmp/hk/pre-push" origin url) >/dev/null 2>&1; got=$?
  if { [ "$want" = allow ] && [ "$got" = 0 ]; } || { [ "$want" = refuse ] && [ "$got" != 0 ]; }; then echo "PASS $name (want $want, exit $got)"
  else echo "FAIL $name (want $want, exit $got)"; bad=1; fi
}
mark "$c1"; mark "$c2"
run "T1 main ff to origin/m17 tip, marker" allow "$c2" "refs/heads/m17 $c2 refs/heads/main $c1"
run "T2 main to a commit that is not origin/m17's tip" refuse "$c1" "refs/heads/m17 $c1 refs/heads/main $c0"
unmark "$c2"
run "T3 main ff, no marker" refuse "$c2" "refs/heads/m17 $c2 refs/heads/main $c1"
mark "$c2"
run "T4 main non-fast-forward" refuse "$c2" "refs/heads/m17 $c2 refs/heads/main $cs"
run "T5 new annotated tag m17.6 on origin/main's tip, marker" allow "$c1" "refs/tags/m17.6 $tag1 refs/tags/m17.6 $zero"
run "T6 annotated tag on a commit that is not origin/main's tip" refuse "$c2" "refs/tags/m17.7 $tag2 refs/tags/m17.7 $zero"
run "T7 moving an existing tag" refuse "$c1" "refs/tags/m17.6 $tag1 refs/tags/m17.6 $c0"
run "T8 tag foo" refuse "$c1" "refs/tags/foo $tagf refs/tags/foo $zero"
run "T9a delete main" refuse "$c2" "(delete) $zero refs/heads/main $c1"
run "T9b delete a tag" refuse "$c1" "(delete) $zero refs/tags/m17.6 $tag1"
run "T10a m17 fast-forward, marker" allow "$c2" "refs/heads/m17 $c2 refs/heads/m17 $c1"
run "T10b feature/x fast-forward, marker" allow "$c2" "refs/heads/feature/x $c2 refs/heads/feature/x $c1"
run "T11 refs/heads/other" refuse "$c2" "refs/heads/other $c2 refs/heads/other $c1"
unmark "$c1"
run "T12 annotated tag on origin/main's tip, no marker" refuse "$c1" "refs/tags/m17.6 $tag1 refs/tags/m17.6 $zero"
echo "pre-push-route-test: $([ "$bad" = 0 ] && echo 'all cases PASS' || echo 'some cases FAIL')"
exit $bad
