# f3 report: wave 4 review fixes for j5 and j6

tests-first: exempt (added cases pin behavior already correct; the single-call change is a refactor, existing tests prove it).

## Files changed
- packages/party_host/test/city/stop_gate_reveal_test.dart: long-name test now runs at 640x360, 960x540, 960x600 and 1920x1080 (`_longNameSizes`); new tests for a host-phone rival as target (line "Mia ... Sam") and a rival id missing from the roster (fallback name from `NightText.playerName(null, 0)`); `_mount` got `isRivalListed`, `_pickRival` got `targetId`; the map-size test is renamed "smoke test: ..." (it compares two setups).
- packages/party_host/lib/src/night/night_final.dart: new `finalOutcome` (champions and reason from one `championResult()` call); `finalChampions` and `finalChampionReason` keep their signatures and delegate to it; Quick nights unchanged.
- packages/party_host/lib/src/ui/night_scoreboard_screen.dart: build uses `finalOutcome` once.
- packages/party_host/test/night_final_test.dart: over-long test title wrapped as dart format does.

## Checks
tools/mine.sh: ok (67 tests in packages/party_host, format and analyze clean).
Computed values: none (expectations are text from ShopText/NightText).

## Questions
- The brief named the test at night_final_test.dart:266 as over-long; mine.sh also reformatted 5 files in total.
- `finalChampionReason` passes `const []` players to `finalOutcome` (unused on City nights, and it returns null early on Quick nights only via city == null). Could be dropped if the tests moved to `finalOutcome`.

## Commit message
remoteshop1a f3: gate reveal test cases, one champion chain call

Gate reveal long-name test runs at four sizes; new tests for a host-phone
rival and a rival missing from the roster; the map-size test is named a
smoke test. The scoreboard computes the City champion chain once via
finalOutcome. Title wrap in night_final_test.

## Status row
remoteshop1a f3: wave 4 review findings 3-7 and the single-call could done; the 640x360 three-shared-winners overflow stays open for the driver.

## Delete
- none
