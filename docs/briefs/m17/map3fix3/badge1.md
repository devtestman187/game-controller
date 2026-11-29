job: map3fix3 badge1 — phone seat-number badge digits at least 12 px physical (f-b)
stop: no Plaza pill, gate or scale change; do not touch ui/city_stop_view.dart
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/map3fix3/MUSTHAVES.md · packages/party_host/lib/src/city/art/city_character.dart:100-160 (_paintBadge, cityBadgeRadiusShare, cityBadgeOffsetShare) · packages/party_host/lib/src/city/art/city_overlay_painter.dart (where tokens are drawn; phone and pixelRatio are known there) · packages/party_host/test/city/art/city_character_test.dart · city_overlay_painter_test.dart
changes: cityBadgeRadiusShare · _paintBadge (new pixelRatio/phone input) · paintCityToken signature if it needs the ratio
turns: 60
model: sonnet
expected-min: 35
tests-first: exempt the 12 px case fails on the base; write it first and run it
do:
1 The badge digit's font is at least 12 physical px on every frame: font logical px >= 12 / pixelRatio, so on the phone host frame (1200x540@0.667) 18 logical px, 36 stage units. The disc grows with the digit (radius = digit height share as now, never smaller than before). TV and tablet look unchanged when their digits already pass.
2 Thread the pixel ratio (and phone flag if needed) from the overlay painter to the badge; keep call sites compiling (named, optional where it keeps other tests unchanged).
3 The grown badge must not cover the head's face more than before: keep it at the head's bottom-right (offset share unchanged) and say in the report how many stage units it grew. Do not move any Plaza pill or gate pill; the final head test (a later job) checks badges against them.
4 Tests: for 3 frames and seats 1-8 the badge digit's physical font px >= 12 (expose a public helper `double cityBadgeFontPx(...)` to assert on, no pixel scraping) and the badge rect on the phone frame; TV/tablet unchanged. Fix any golden or pinned numbers.
5 US spelling in comments/private names of files you touch (center, color); never rename a name used in other files; list those left. Run dart analyze on changed files.
allow: packages/party_host/lib/src/city/art/city_character.dart · packages/party_host/lib/src/city/art/city_overlay_painter.dart · packages/party_host/test/city/art/city_character_test.dart · packages/party_host/test/city/art/city_overlay_painter_test.dart · docs/briefs/m17/map3fix3/badge1-report.md
check: format analyze
rules: docs/briefs/m17/map3fix3/MUSTHAVES.md
report: docs/briefs/m17/map3fix3/badge1-report.md
