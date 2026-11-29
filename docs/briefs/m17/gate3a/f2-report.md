# f2 report: city_night_frame_test restart test

## Summary

Test-only change in `packages/party_host/test/systest/city_night_frame_test.dart`. No lib change; the restart test's
expectations (open stop restarts from its start, picks lost, no double payout) are untouched.

- Restart test: the first host is now closed with `await first.t.close()` before the second rig opens. `Systest.close`
  disposes the container, the phones, the host and the server, and it is guarded by `_closed`, so the explicit
  `first.container.dispose()` was removed (it would dispose the container twice). The comment now says what is closed.
- `systestWidgets` closes every open Systest again at the end. `close()` returns at once when `_closed` is set, so the
  second close of `first` is a no-op and does not throw.
- `dir!` removed: `if (dir == null) fail('no temp directory');` comes first, then `dir` is used without `!` in the
  tear-down and in `DiskPrefs(dir)`.
- Line 79 was not changed: it is exactly 120 columns (`wc -m` gives 121 with the newline). `dart format` reports
  0 changed, so the brief's "121 columns" premise was off by one.

Checks:
- `tools/mine.sh`: format OK (1 file, 0 changed), analyze OK, touched tests OK (3 tests, packages/party_host).
- `dart analyze` on the file: No issues found.
- No expectation was computed or changed; no value needed reporting.

Self-check (docs/review-rules.md part A):
1. Host setups: the restart test uses the menu host look with a DiskPrefs file; the other host setups are not touched.
2. Kept state: the first rig's server, host, phones and container are closed before the second opens; the tear-down
   deletes the temp directory. Covered by the restart test's teardown.
3. Combination with pause menu, away, get ready, dropped link, results, leaving: not touched by this change.
4. Only the allowed file and this report were written.
5. No stop needed.
6. Looks: the test keeps `HostLook.menu`; no sizes or pixel heights changed.

## Hand-over

Nothing open in this job. The restart test's behaviour was not changed; only its teardown order and the null check.

## Commit message — a draft

Test: close the first host before the restart test reopens

Restart test in city_night_frame_test now calls first.t.close() before the second rig opens,
so the first server, host, phones and container are let go and their timers stop. The explicit
container dispose is dropped because close() already disposes it. The temp directory is null-checked
with fail() instead of dir!. No lib change; the restart expectations are unchanged.

## Status row

f2 done: restart test closes the first host, `dir!` removed (test file only; mine.sh and dart analyze clean).
Open: none from f2.

## Delete

- none
