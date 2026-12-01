# k5 report: keep the phone awake while it is joined to a screen

## Summary

Done. A phone joined to a TV now holds the screen on, as a phone that hosts already does. The phone host rule (party_host keep_awake.dart) is unchanged, and no protocol, wire or package changed.

Files changed:
- `controller_app/lib/src/providers/client_awake.dart` (new): `kClientAwakeWindow` (`Duration(seconds: 60)`) and `clientKeepAwakeProvider` (`NotifierProvider<ClientKeepAwakeNotifier, bool>`). Held while the TV status is `connected`; on `reconnecting` it is held for the window, and a reconnect inside the window cancels it; every other status releases at once; dispose releases if held; while this phone hosts it does nothing.
- `controller_app/lib/src/providers.dart`: `export 'providers/client_awake.dart';` (after `choices.dart`, in order).
- `controller_app/lib/main.dart`: `ControllerApp.build` calls `ref.listen(clientKeepAwakeProvider, (_, _) {})`, so the app root keeps the provider alive. It is a listen, not a watch, so the root does not rebuild each time the flag changes.
- `controller_app/test/client_keep_awake_test.dart` (new): 9 tests, all passing.

Not changed: `keep_awake_test.dart`, `look_prefs_test.dart`, `support/host_app.dart` (allowed, but no change was needed; `keep_awake_test.dart` and `look_prefs_test.dart` pass unchanged).

Tests-first: before `client_awake.dart` existed, the new test file failed to compile. Real output: `error - test\client_keep_awake_test.dart:7:8 - Target of URI doesn't exist: 'package:controller/src/providers/client_awake.dart'`, then `Undefined name 'clientKeepAwakeProvider'` and `Undefined name 'kClientAwakeWindow'`, then `FAILED loading ... client_keep_awake_test.dart`. That is a compile failure, not a behavioural one: the brief's "never awake while joined" could not be shown as a runtime failure, because the symbols did not exist.

Computed test values:
- Drop window: `reconnecting` at t=0 gives `[true]`; `pump(kClientAwakeWindow - 1 s)` (59 s) gives `[true]`; `pump(1 s)` (60 s total) gives `[true, false]`.
- Reconnect inside window: `connected`, `reconnecting`, pump 30 s, `connected`, pump 60 s gives `[true]` (no release after the cancelled window).
- Failed in window: `[true, false]` at once, and still `[true, false]` after pumping 60 s.
- Dispose while held: `[true, false]`.
- Hosting: `connected` gives `[true]`; start hosting then pump gives `[true]` (no `false`); stop, pump, then `failed` gives `[true, false]`.
- Android and iOS: `[true]` on connected, `[true, false]` after idle, on each platform (one `testWidgets` per platform).
- Connecting, waitingForCode and pairing: `[]`.
- Left (idle): `[true, false]`.

Checks: `tools/mine.sh` = `OK tests controller_app`, `RESULT: ok: 4 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`. Also `flutter test --no-pub test/keep_awake_test.dart test/look_prefs_test.dart test/client_keep_awake_test.dart` = `All tests passed!` (13 tests). I did not run `tools/check.sh`.

Problems found while building, all fixed:
- Reading `state` in `ref.onDispose` throws ("Cannot use Ref or modify other providers inside life-cycles"). Fixed with a `_held` field.
- `debugDefaultTargetPlatformOverride` may not change inside a test body (the test's own check fails). Fixed with a per-platform `testWidgets` and a `try`/`finally` reset.
- After `hosting.stop()`, `clientStateProvider` keeps the host's own client until something reads it. Riverpod rebuilds it on read. The test reads it, as the app's screens do; the app itself is not proven here.
- The stale `_hosted` flag: `stop()` does not change `hostingProvider`'s state, so the hosting listener does not fire on stop. `_apply` now re-reads `live` each time.

Self-check (review-rules part A):
1. Host setups: a TV host and a "Play on this phone" / "Show on this device" host are unaffected; `keep_awake_test.dart` passes unchanged. The hosting test covers the phone host. A joined phone is covered by the client tests. A peer one build older: no wire change, so n/a.
2. Kept state starts on `connected` and ends on any other status, on the window's end, or on dispose. With nothing going on it is released (`false`, no `set` call).
3. Combinations: dropped link (window tests); host away and player away, pause menu, "Get ready", results: not directly tested; this provider reads only the client status and hosting, so those screens do not change it. Leaving: `idle` releases at once. Hosting: the hosting test.
4. Stayed in the allowed files.
5. Stop rather than overstep: nothing needed.
6. Looks: no widget or look was added, so no size test applies.

## Hand-over

- Commit: the files above (4 changed, 1 report). Nothing is staged.
- Not run: `tools/check.sh`, and no device run (the awake call is a platform plugin, faked in tests).

## Questions and suggestions

1. The brief asked for `kClientAwakeWindow = 60 s` as a constant. I made it `const Duration kClientAwakeWindow = Duration(seconds: 60)`: the unit is in the type, not in the name, so there is no `...S` suffix. Should it be `kClientAwakeWindowS` as an int, to follow the units rule literally?
2. The hosting stop is noticed only when something reads `clientStateProvider`. The app's screens do, so it works in practice, but this provider does not force that read. Worth a reviewer's eye.
3. The provider assumes it is built at launch, before any TV is joined (first status `idle`). If it were first read while already `connected`, it would not hold the screen until the next status change. The root listen in `main.dart` avoids that in the app.
4. `ref.listen(clientKeepAwakeProvider, (_, _) {})` in `ControllerApp.build` is a listen used only to keep the provider alive. An alternative is a small dedicated root widget or a `keepAlive` on the provider; either would be a design change, so I did not make it.
5. The pause menu, "Get ready" and results combinations are not covered by these tests, because this rule does not read those states.

## Commit message — a draft

Keep the phone awake while it is joined to a TV

Phones that join a TV (controller role) can dim or lock mid-game, which pauses the round. Hold the screen on while the TV status is connected, as a hosting phone already does (owner 1A).
A dropped link holds it for kClientAwakeWindow (60 s), then releases; any other status releases at once.
The rule steps aside while this phone hosts, so the host rule keeps owning the screen there.
New clientKeepAwakeProvider, mounted from the app root (ControllerApp), with 9 tests.
Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

- k5 (1A keep the phone awake while joined): done: the joined-phone rule and its tests (9, passing); open: device check that the screen stays on during a real game, and a reviewer's check of the hosting-stop read (question 2).

## Delete

- none
