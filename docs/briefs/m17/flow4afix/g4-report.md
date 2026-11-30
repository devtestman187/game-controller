# g4 report

## Files
- packages/party_host/test/city/city_stop_banner_render_test.dart (new): mounts the host-phone stop with the gate pick open under the TV look at 1920x1080 (TV, frame 960x540), 1280x800 (tablet, 960x600), 800x360 (phone, 1200x540), writes `stop-banner-<frame>.png` and `overlap.txt` to FLOW4AFIX_RENDER_DIR (default E:/AI/m17-scoping/flow4afix-renders), asserts both keys exist and the PNG decodes and is not flat.

## Checks
tools/mine.sh: ok (format, analyze, 1 test).

## Overlap lines
Pasted by the driver (device px, via HostFrame). The worker could not read outside the worktree. The files were written to E:/AI/m17-scoping/flow4afix-renders/overlap.txt, but this session may not read outside the worktree, so I could not see them. Read that file for the lines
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

## Overlap lines (driver)
- tv banner=Rect.fromLTRB(64.0, 144.0, 1856.0, 380.0) timer=Rect.fromLTRB(288.0, 604.8, 796.5, 684.8) overlap=false
- tablet banner=Rect.fromLTRB(42.7, 96.0, 1237.3, 253.3) timer=Rect.fromLTRB(192.0, 451.2, 531.0, 504.5) overlap=false
- phone banner=Rect.fromLTRB(21.3, 48.0, 778.7, 126.7) timer=Rect.fromLTRB(96.0, 201.6, 265.5, 228.3) overlap=false

## Self-check
1-5 not applicable (a render tool, no lib change). 6: TV look only, three frames (side-by-side verdict in E:/AI/m17-scoping/flow4afix-sidebyside.md).
