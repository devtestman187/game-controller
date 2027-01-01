#!/usr/bin/env bash
# Checks that the Android and the iOS preset of export_presets.cfg take the same pack settings: the filters and the
# encryption settings decide which files a pack holds. Reads the settings file only; exports nothing.
# Texture options are left out on purpose: the D1 packs held the same files with different texture options.
#
# Usage: newgame/tools/pack-same.sh [export_presets.cfg]
set -u
cfg="${1:-$(dirname "$0")/../export_presets.cfg}"

# value_of <preset name> <key>: the value of the key in that preset's section, empty when there is none.
value_of() {
  tr -d '\r' <"$cfg" | awk -v want="name=\"$1\"" -v key="$2" '
    /^\[/ { on = 0; next }
    /^name=/ { on = ($0 == want); next }
    on && index($0, key "=") == 1 { print substr($0, length(key) + 2) }'
}

status=0
for key in export_filter include_filter exclude_filter encrypt_pck encrypt_directory \
  encryption_include_filters encryption_exclude_filters; do
  android="$(value_of Android "$key")"
  ios="$(value_of iOS "$key")"
  # A key missing from either preset counts as different.
  if [ -z "$android" ] || [ -z "$ios" ] || [ "$android" != "$ios" ]; then
    echo "FAIL pack-same: $key differs between the Android and iOS presets"
    status=1
  fi
done
if [ "$status" = 0 ]; then
  echo "ok pack-same: the Android and iOS presets pack the same files"
fi
exit "$status"
