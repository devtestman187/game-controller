#!/usr/bin/env bash
# Checks that the normal (not Godot) app builds are unchanged by the Godot test
# gate: builds each app at a base commit and at HEAD, both without the godotTest
# switch, and compares the two APKs.
#   tv_test_app    release APK (flutter build apk --release)
#   controller_app debug APK   (flutter build apk --debug)
#
# Usage: tools/godot-normal-build-compare.sh <base-sha> <work-dir> [apps]
#   <base-sha>  the commit before the Godot test work.
#   <work-dir>  a folder that does not exist yet and is outside the repo; the
#               script makes it and exports both trees into it with git archive
#               (no worktrees, no git state change).
#   [apps]      optional, space-separated: tv_test_app, controller_app, or
#               "tv_test_app controller_app" (the default). The env var APPS
#               does the same when this argument is left out.
#
# Prints one PASS or FAIL line per item, each with the app name, and one overall
# line (PASS overall / FAIL overall). Exit 0 only if all items pass. Each build
# has its own timeout (BUILD_TIMEOUT, seconds).
set -u

BASE_SHA="${1:-}"
WORK_DIR="${2:-}"
APPS="${3:-${APPS:-tv_test_app controller_app}}"
BUILD_TIMEOUT="${BUILD_TIMEOUT:-900}"

if [ -z "$BASE_SHA" ] || [ -z "$WORK_DIR" ]; then
  echo "usage: tools/godot-normal-build-compare.sh <base-sha> <work-dir> [apps]"
  echo "  apps: tv_test_app, controller_app or both (default: both)"
  exit 2
fi
if [ -z "${APPS// /}" ]; then
  echo "usage: no apps given (use tv_test_app, controller_app or both)"
  exit 2
fi
for APP in $APPS; do
  case "$APP" in
    tv_test_app|controller_app) ;;
    *) echo "usage: unknown app '$APP' (use tv_test_app, controller_app or both)"; exit 2 ;;
  esac
done
if [ -e "$WORK_DIR" ]; then
  echo "FAIL work-dir: $WORK_DIR already exists; give a fresh folder"
  exit 2
fi

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT" || exit 2
mkdir -p "$WORK_DIR/base" "$WORK_DIR/head" || exit 2

# The gate is closed: none of the switches may be set for either build.
unset ORG_GRADLE_PROJECT_godotTest GODOT_TEST GODOT_TEST_PCK

export_tree() { # <rev> <dir>
  git archive "$1" | tar -x -C "$2"
}

build() { # <dir> <app> <mode: release|debug> <label>
  (cd "$1/$2" && timeout "$BUILD_TIMEOUT" flutter build apk "--$3" > "$WORK_DIR/$2-$4-build.log" 2>&1)
}

echo "export base $BASE_SHA"
export_tree "$BASE_SHA" "$WORK_DIR/base" || { echo "FAIL export base"; exit 1; }
echo "export HEAD"
export_tree HEAD "$WORK_DIR/head" || { echo "FAIL export head"; exit 1; }

RC=0
for APP in $APPS; do
  MODE=release
  PROC=processReleaseManifest
  if [ "$APP" = "controller_app" ]; then
    MODE=debug
    PROC=processDebugManifest
  fi

  echo "build base $APP"
  build "$WORK_DIR/base" "$APP" "$MODE" base || { echo "FAIL build base $APP (see $WORK_DIR/$APP-base-build.log)"; exit 1; }
  echo "build head $APP"
  build "$WORK_DIR/head" "$APP" "$MODE" head || { echo "FAIL build head $APP (see $WORK_DIR/$APP-head-build.log)"; exit 1; }

  BASE_APK="$WORK_DIR/base/$APP/build/app/outputs/flutter-apk/app-$MODE.apk"
  HEAD_APK="$WORK_DIR/head/$APP/build/app/outputs/flutter-apk/app-$MODE.apk"
  BASE_MAN="$WORK_DIR/base/$APP/build/app/intermediates/merged_manifests/$MODE/$PROC/AndroidManifest.xml"
  HEAD_MAN="$WORK_DIR/head/$APP/build/app/intermediates/merged_manifests/$MODE/$PROC/AndroidManifest.xml"

  timeout 300 python -I - "$APP" "$BASE_APK" "$HEAD_APK" "$BASE_MAN" "$HEAD_MAN" <<'PY' || RC=1
import sys, zipfile

app, base_apk, head_apk, base_man, head_man = sys.argv[1:6]
ok = True


def report(name, passed, detail=""):
    global ok
    ok = ok and passed
    print(("PASS" if passed else "FAIL") + " " + app + " " + name + (": " + detail if detail else ""))


try:
    base = zipfile.ZipFile(base_apk)
    head = zipfile.ZipFile(head_apk)
except Exception as e:  # missing or broken APK
    print("FAIL " + app + " apks: " + str(e))
    sys.exit(1)

base_names = sorted(base.namelist())
head_names = sorted(head.namelist())
report(
    "same file list",
    base_names == head_names,
    "" if base_names == head_names else "only base: %s; only head: %s" % (
        sorted(set(base_names) - set(head_names))[:5], sorted(set(head_names) - set(base_names))[:5]),
)
godot_libs = [n for n in head_names if "libgodot" in n]
report("no libgodot*.so", not godot_libs, ", ".join(godot_libs[:3]))
hits = []
for n in head_names:
    if n.endswith(".dex") and b"org/godotengine" in head.read(n):
        hits.append(n)
report("no org/godotengine in any dex", not hits, ", ".join(hits))
pcks = [n for n in head_names if n.endswith(".pck")]
report("no .pck", not pcks, ", ".join(pcks))
try:
    same = open(base_man, "rb").read() == open(head_man, "rb").read()
    report("identical merged manifest", same)
except OSError as e:
    report("identical merged manifest", False, str(e))
sizes = (sum(i.file_size for i in base.infolist()), sum(i.file_size for i in head.infolist()))
print("INFO %s unpacked bytes base %d, head %d" % ((app,) + sizes))
sys.exit(0 if ok else 1)
PY
done

if [ "$RC" -eq 0 ]; then
  echo "PASS overall"
else
  echo "FAIL overall"
fi
exit "$RC"
