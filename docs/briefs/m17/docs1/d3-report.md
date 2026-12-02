# docs1 d3 report: "Before first public release" block in STATUS.md

## Summary

Appended a section "## Before first public release" with five bullets to the end of docs/briefs/m17/STATUS.md. No other STATUS text changed, and no other file was touched.

## Files changed

- `docs/briefs/m17/STATUS.md`: new final section with bullets (a) to (e) from the brief. Each bullet carries its source in brackets, using only the quoted lines.
- `docs/briefs/m17/docs1/d3-report.md`: this report.

## Source checks

- (b) STATUS.md:156 and (c) STATUS.md:159: both quotes match the file.
- (c) packages/party_host/lib/src/night/night_setup_options.dart:19: the quote matches.
- (d) packages/puzzle_game/lib/src/settings.dart: `FuseParams` exists (line 166).
- (a), (b) scoping decisions-log, (d) and (e) scoping RESUME.md: these sit outside the repository and were not checked here; the quotes are taken from the brief as given.
- Related but not the cited source: docs/code-health.md:357 says the same about "Try the shop" and the Games card sizes (340/186 -> 294/140). I did not use it as a source.

## Checks

- `tools/mine.sh` (no arguments): ok. 0 files formatted, 0 packages analyzed, 0 packages tested. The brief's `check: format` covers Markdown only, so nothing ran on it.
- `tools/mine.sh docs/briefs/m17/STATUS.md`: refused with "BAD INPUT: no arguments"; it takes no file arguments. Run once with no arguments instead.

## Questions

1. The (d) result of the young-player playtest is not in the repository. The bullet says "result not recorded (source not found)". Should the owner supply the result?
2. The (a) and (e) quotes come from the scoping folder, which is outside this repository. Should they be re-checked there before the public release?

## Commit message — a draft

docs(m17): add "Before first public release" checklist to STATUS

Append five items to docs/briefs/m17/STATUS.md that must be done before the
first public release: hide "Try the shop" and restore Games card sizes,
the Bumper map restore, the Rotating chooser (hidden, moved to M17b), the
young-player playtest and fuse lock, and the held group night with 3+ phones.
Each item cites its source line. No other STATUS text changed.

## Status row

docs1 d3: done. "Before first public release" section (5 sourced bullets) appended to STATUS.md. Open: the playtest result (not in repo) and re-checking the two scoping-folder quotes.

## Delete

- none
