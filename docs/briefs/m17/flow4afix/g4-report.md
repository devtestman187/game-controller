# g4 report

## Files
- packages/party_host/test/city/city_stop_banner_render_test.dart (new): mounts the host-phone stop with the gate pick open under the TV look at 1920x1080 (TV, frame 960x540), 1280x800 (tablet, 960x600), 800x360 (phone, 1200x540), writes `stop-banner-<frame>.png` and `overlap.txt` to FLOW4AFIX_RENDER_DIR (default E:/AI/m17-scoping/flow4afix-renders), asserts both keys exist and the PNG decodes and is not flat.

## Checks
tools/mine.sh: ok (format, analyze, 1 test).

## Overlap lines
NOT PASTED. The files were written to E:/AI/m17-scoping/flow4afix-renders/overlap.txt, but this session may not read outside the worktree, so I could not see them. Read that file for the lines
`<frame> banner=<rect> timer=<rect> overlap=<true|false>`.

## Summary
The test renders three frames at pixel ratio 1 of the device (frame times scale), and measures the Rects without failing on overlap.

## Hand-over
- Open overlap.txt and the three PNGs in the folder above to judge.
- Unsure: the "TV 960x540 ratio 2.0" frames are rendered as device 1920x1080 at ratio 1 (as in city_stop_gate_pick_test), so the PNG is 1920x1080, not 960x540 at ratio 2 in logical size; Rects are in device px, not frame units.
- The pick's end timer never fires (scheduler stub) and the run future is left open on purpose.

## Commit message
flow4afix g4: render the stop gate banner and measure it against the timer

New test city_stop_banner_render_test writes stop-banner PNGs for the TV,
tablet and phone host frames and overlap.txt with the banner and timer
Rects per frame. It fails on no overlap; the overlap is a finding.

## Status row
g4: banner render and overlap measure test added; overlap lines still to be read from the render folder.

## Delete
- none
