## Summary

Verdict: small fixes
Counts: must 2 · should 5 · could 6
1. Both `_renderDir` helpers catch `FileSystemException` and return null, so an unwritable folder passes every test with no PNG written (party :66, controller :35).
2. Three `!` on nullable results (party :77, :79; controller :71) are not proven by the line before.
3. The brief's one assertion, "the PNG was written", is vacuous whenever the folder cannot be made (see 1).

## Findings

- **must** packages/party_host/test/city/remoteshop1a_render_test.dart:66 `_renderDir` catches `FileSystemException` and returns null, so `_save` skips the write (line 88) and the file check (line 92) passes; with an unwritable RS1A_RENDER_DIR all 48 host tests go green with no PNG → let the exception propagate, or `fail()` with the folder name, and drop the catch.
- **must** controller_app/test/remoteshop1a_phone_render_test.dart:35 the same catch-and-null in `_renderDir`, so the phone test passes without writing `phone-shop-*.png` (line 73 accepts null) → same fix as the party file.
- **should** packages/party_host/test/city/remoteshop1a_render_test.dart:77 `(await image.toByteData(...))!` and :79 `bytes!` on the nullable `runAsync` result are not proven by the line before → check for null and throw a `StateError` with a message instead of `!`.
- **should** controller_app/test/remoteshop1a_phone_render_test.dart:71 `png!` inside the `runAsync` closure is the same unproven bang (`png` is `Uint8List?` from line 64) → check once, then write.
- **should** packages/party_host/test/city/remoteshop1a_render_test.dart:100 `schedule(Duration after, ...)` never reads `after`, which breaks the no-unused-parameter rule → record `after` with each fire and assert in `_passPick` (line 257) that the wait is `gatePickDuration`, so the fake checks something.
- **should** packages/party_host/test/city/remoteshop1a_render_test.dart:88 the path is built by string concatenation with `/`, and the guidelines say to use `path` (party_host already depends on `path: ^1.9.1`, pubspec line 31) → `p.join(directory.path, '...')` with `import 'package:path/path.dart' as p;`.
- **should** controller_app/test/remoteshop1a_phone_render_test.dart:75 `pumpWidget(SizedBox())` then :76 `pump(Duration(seconds: 4))` is a bare, unexplained 4 s flush of the 12 s pick timer → name the constant with its reason, or show that `ChoicesOverlay` cancels the timer on dispose and drop the pump.
- **could** packages/party_host/test/city/remoteshop1a_render_test.dart:209 `_mountStop` is 46 lines (guideline: about 40) → move the `StopRounds` override list (lines 224-240) into a helper that returns the overrides.
- **could** packages/party_host/test/city/remoteshop1a_render_test.dart:267 `while (bolts < tileCost) saveBolts('p3')` has no bound and hangs the test if `saveBolts` adds nothing → loop a computed number of times, or fail after a bound.
- **could** packages/party_host/test/city/remoteshop1a_render_test.dart:298 `_save` can throw before `rig.finish` (:299), leaving the reveal's run pending; the report's self-check 2 ("awaited with `finish` before teardown") holds only on success → call `finish` from `addTearDown` or a `finally`.
- **could** packages/party_host/test/city/remoteshop1a_render_test.dart:184 the doc comment describes the `_mountStop` set-up (Mia, Sam, the gate) but sits on the `_Rig` class → move it to `_mountStop` at :209.
- **could** controller_app/test/remoteshop1a_phone_render_test.dart:30 `_renderDir` is copied from packages/party_host/test/city/remoteshop1a_render_test.dart:61 word for word → accept the duplicate (packages do not share test helpers here) and say so in one comment, or leave as is.
- **could** packages/party_host/test/city/remoteshop1a_render_test.dart:46 `final _cityRush = const NightSettings(...)` → `const _cityRush = ...`, a style point only.

## Decisions to confirm

- Host scenes render in the TV look only (packages/party_host/test/city/remoteshop1a_render_test.dart:129-131, `HostLook.tv`). Rule A6 asks for the menu look too, and the "phone host 640x360" frame is drawn in the TV look. The reason (TV-look acceptance images) is in the report's self-check, not in the brief.
- File names carry the logical size, but the PNG is the device size: "960x540" is 1920x1080 pixels and "1200x540" is 800x360 (party :52-55, :88). Anyone reading the names will expect the wrong pixel size.
- The phone file drops the seat segment: `phone-shop-667x375-after.png` (controller :70) against the brief pattern `<scene>-<w>x<h>-<seats>seats-<side>.png`. The card has no seat count, but the pattern was not met literally.
- The default folder `E:/AI/m17-scoping/remoteshop1a-renders` is a literal in both files (party :31, controller :16). The brief names it, so it is allowed; flagged because of the path-literal rule.
- "Passes on the base by design": the brief exempts it from tests-first, but review rule D says a new test that passes on the old code is a must. The owner should confirm the exemption covers this.
- The phone card's crop is "the nearest RepaintBoundary above ChoicesOverlay" (controller :61-63). The report says the crop is unchecked; an unseen crop may be wrong.

## Could not check

- Compile and pass on 319db4fb, which the brief requires: not run. I did not check the base out, and I did not check the named APIs (hostFrameBuilder, StopRounds, nightScheduleProvider, gateCardPrefix, stopBuildId, StubRoundPlacing, TestRoster, loadLookFonts) against the base.
- The `tools/mine.sh` result and the list and sizes of the 49 PNGs: not run and not seen. The brief asked for the list and the sizes; the report says the sandbox blocked it, so that item is open.
- Whether `ChoicesOverlay` cancels its 12 s timer on dispose (controller :75-76): not read.
- Whether `saveBolts` adds Bolts on each call (party :267-269): not read.
- docs/briefs/m17/remoteshop1a/run-findings.md: searched for wave 6, r1 and these file names; no entries match.
