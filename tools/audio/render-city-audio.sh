#!/usr/bin/env bash
# Renders the City Rush music and sounds (audio6a) and encodes them to
# assets/audio/ the way README.md says. Masters: tools/audio/final/city-wav/.
#
#   tools/audio/render-city-audio.sh
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
masters="$here/final/city-wav"

cd "$root"
dart run tools/audio/city_music.dart
dart run tools/audio/city_sounds.dart

for wav in "$masters"/*.wav; do
  name="$(basename "$wav" .wav)"
  ffmpeg -y -loglevel error -i "$wav" -map_metadata -1 -c:a libvorbis -q:a 6 -ac 1 -ar 44100 "$root/assets/audio/$name.ogg"
  printf '%-22s %s s\n' "$name" "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$root/assets/audio/$name.ogg")"
done
