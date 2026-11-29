job: map3fix3 plaza1 — phone Plaza name pill clear of tokens; "Centre Plaza" becomes "Center Plaza" (f-a, f-d)
stop: no scale, badge or gate change; only city_marks.dart and its test
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/map3fix3/MUSTHAVES.md · packages/party_host/lib/src/city/art/city_marks.dart (name pills part: _plazaCentre, _namePills, paintCityNames, pill rect) · packages/party_host/test/city/art/city_marks_test.dart · E:/AI/m17-scoping/city-map-spec.md:54-56
changes: 'Centre Plaza' text (now 'Center Plaza') · _plazaCentre · cityPlazaPillRect (new public, the Plaza pill's rectangle for a frame)
turns: 60
model: sonnet
expected-min: 35
tests-first: exempt the clash cases fail on the base only once the position moves; write the test first and run it to prove it fails
do:
1 Add `Rect cityPlazaPillRect(CityStage stage, {required bool phone, required double pixelRatio})` returning exactly the rect paintCityNames draws (share the code, no copy).
2 Phone host frame (1200x540@0.667, phone: true): move the Plaza pill so no token head or ring ever covers it, for any of the 8 seats on any tile 0-5 of any road (tokens: head center = tile center minus 27 units, head radius 30, ring 37; see cityTokenHeadUnits and cityHeadRaiseShare in city_character.dart). In phone-8p seats 4 and 8 covered it. The spec says "under the fountain"; the phone may deviate (put it where no road tile's token reaches: search the free ground, must stay on the board stage, clear of the Bolts strip y>=930 and of the fountain star). TV and tablet keep their position and size.
3 Text 'Center Plaza' (US spelling) everywhere in lib and in the tests that assert it. Comments and private names in city_marks.dart: US spelling (center, color); do not rename public names used in other files.
4 Test (new cases in city_marks_test.dart): for phone and for TV and tablet frames, every road cell of every road (all 6 tiles of all 8 roads) puts a token whose head circle and ring miss cityPlazaPillRect on the phone frame; the TV and tablet cases assert the same and, if they fail on the base, report which tiles clash (do not move TV/tablet then, report).
5 Report the old/new phone pill center in stage units (the spec gets this deviation). Run dart analyze on changed files.
allow: packages/party_host/lib/src/city/art/city_marks.dart · packages/party_host/test/city/art/city_marks_test.dart · docs/briefs/m17/map3fix3/plaza1-report.md
check: format analyze
rules: docs/briefs/m17/map3fix3/MUSTHAVES.md
report: docs/briefs/m17/map3fix3/plaza1-report.md
