# Device checklist (manual checks)

Source: S3 in `docs/test/system-test-plan.md` (sections 2 and 6). One row per check that automation cannot do yet. Fill the "Build tested" column at each run. The list shrinks as automation grows; the real-hardware rows stay.

Who runs a row: the agent, wherever a device or emulator allows it. Owner hands are only for the narrow cases in plan section 6: the first public release's hardware list, a change only hardware can check, a one-time setup. Ask once, batched, say why and how long.

## When rows run

| Trigger | Rows |
|---|---|
| Every tester build | None by hand (automated only) |
| After a major UX change | Rows for the affected screens (D4, D6, D8) |
| After a protocol change | D1, D2, D3, D5, D9 |
| Before each public release | All rows. Agent runs what it can; one batched owner ask for the hardware-only rows (D1, D2, D7, D10) |
| Periodic (monthly or every 4th tester build, after a Flutter bump) | D3, D5, D8, D9 on the tablet or emulator |
| Open device checks from m17.1-m17.5 (whenever device checks are done; nothing needed now) | D12-D32 |

## Rows

| # | Check | Device | Steps | Pass line | Runs | Build tested |
|---|---|---|---|---|---|---|
| D1 | Real Android TV, full night | Real Android TV + one phone | Install TV app, start a night, pair a phone on Wi-Fi, play one round, finish the night | TV and phone stay in step, remote focus works, night result shows | Before public release; after a TV remote or focus change (owner) | |
| D2 | iPhone, full night | Real iPhone | Install the TestFlight build, pair with a TV, play one round | Controller fits the screen (landscape), buttons answer, no clipped text | Before public release (owner) | |
| D3 | TV restart resume, real process | Windows TV, then Android TV | Start a night, play to round 2, kill the TV app process, start it again | Night resumes at the saved round. Round 0 and ended nights do not resume | After a protocol or save change; before public release. Windows by agent; Android TV by owner | |
| D4 | Wi-Fi discovery, "Search again" | Phone + TV on home Wi-Fi | Open the phone app with the TV off, turn the TV on, tap Search again | TV appears within a few seconds and pairs | Before public release; after a discovery change | |
| D5 | Drop under 30 s | Phone + TV | Mid-round, switch the phone off Wi-Fi for 10 s, switch back | Phone rejoins, same player, round goes on | After a protocol change; periodic | |
| D6 | Drop over 30 s | Phone + TV | Switch the phone off Wi-Fi for 40 s, switch back | Player was removed; phone gets back to the join screen, night goes on for the others | After a protocol change; periodic | |
| D7 | Guest or isolated Wi-Fi | Phone + TV on a guest network | Try to pair | Clear failure message, no crash (owner records the result; mDNS may be blocked) | Once before the first public release (owner) | |
| D8 | Kids preset and settings reset, persisted | Any phone and TV | Pick Kids preset, change a setting, close and reopen the app, then reset | Settings survive restart; reset returns defaults | After a settings change; before public release | |
| D9 | Old phone in a night | Old phone build (m16.3 APK, no `choices` capability) with an m17 TV | Join a night, play a choice round | Old phone gets answers through the fallback; round completes | After a protocol change; before public release. Unblocked: m16.3 APK now on the release and in the AI folder/old-builds/m16.3 | |
| D10 | Old app vs new app pairing | m16.3 phone with m17 TV, and the reverse | Pair each way | Pairs and plays, or shows a clear message | After a protocol change. Unblocked: old APKs now on the releases and in the AI folder/old-builds. Old iPhone check may be impossible (TestFlight expires) | |
| D11 | Other screen sizes | Pixel Tablet, small phone, emulator | Open connect, home, choices/vote, night result, shop | No overlapping or clipped text | After a major UX change, until the S2 matrix and goldens cover it | |
| D12 | 4-a-side lobby with phones waiting | not specified | "the 4 a side lobby with phones waiting (never checked on a device)" | "the 4 a side lobby with phones waiting (never checked on a device)" | | |
| D13 | Present and fuse (hot-potato present, pop, fuse) on devices | TV and phone | "hot-potato present (chaos A lot, Calm or Lively) pop, fuse and 14 px confetti on TV and phone, and the results line" | "hot-potato present (chaos A lot, Calm or Lively) pop, fuse and 14 px confetti on TV and phone, and the results line" | | |
| D14 | Game-3 gate pick on the host phone | Host phone | "the game-3 gate pick on the host phone" | "the game-3 gate pick on the host phone" | | |
| D15 | Stop reveal tile by tile and stop HUD on the TV | TV | "the stop reveal tile by tile and the stop HUD on the TV" | "the stop reveal tile by tile and the stop HUD on the TV" | | |
| D16 | City Rush music and sounds, lead swell near the Plaza | not specified | "City Rush music and sounds, lead swell near the Plaza" | "City Rush music and sounds, lead swell near the Plaza" | | |
| D17 | Host phone shop panel (Bolts, road, why Build is greyed) and the Roadworks card on a landscape phone | Host phone | "the host phone's shop (Bolts, road, why Build is greyed) and landscape cards" | "the host phone's shop (Bolts, road, why Build is greyed) and landscape cards" | | |
| D18 | Escape under the last-round beat | not specified | "Escape under the last-round beat" | "Escape under the last-round beat" | | |
| D19 | k4 ear check: map music only, iPhone host, Lock in stop, TV once | not specified | not specified (source: gap-audit item 10) | not specified (source: gap-audit item 10) | | |
| D20 | k5 wakelock: a phone joined to a screen stays awake | not specified | "a phone joined to a screen stays awake" | "a phone joined to a screen stays awake" | | |
| D21 | k6 text scale above 1 | not specified | not specified (source: gap-audit item 10) | not specified (source: gap-audit item 10) | | |
| D22 | iPad tip | not specified | not specified (source: gap-audit item 10) | not specified (source: gap-audit item 10) | | |
| D23 | Select/Enter on the Sony start card with the real remote | not specified | not specified (source: gap-audit item 15) | not specified (source: gap-audit item 15) | | |
| D24 | A night with 2+ players goes on into round 1, Start waits for a player, phones get 30 s before away, crown reasons in full | not specified | "a night with 2+ players keeps going into round 1; Start waits until a player joins; phones get 30 s before they count as away; crown reasons in full" | "a night with 2+ players keeps going into round 1; Start waits until a player joins; phones get 30 s before they count as away; crown reasons in full" | | |
| D25 | App hidden over 30 s on the scoreboard, in the stop and in games 2-5 | not specified | not specified (source: gap-audit section C, not run anywhere) | not specified (source: gap-audit section C, not run anywhere) | | |
| D26 | Lock screen | not specified | not specified (source: gap-audit section C, not run anywhere) | not specified (source: gap-audit section C, not run anywhere) | | |
| D27 | Double Next | not specified | not specified (source: gap-audit section C, not run anywhere) | not specified (source: gap-audit section C, not run anywhere) | | |
| D28 | Back swipe | not specified | not specified (source: gap-audit section C, not run anywhere) | not specified (source: gap-audit section C, not run anywhere) | | |
| D29 | Fresh install | not specified | not specified (source: gap-audit section C, not run anywhere) | not specified (source: gap-audit section C, not run anywhere) | | |
| D30 | Killed during the stop | not specified | not specified (source: gap-audit section C, not run anywhere) | not specified (source: gap-audit section C, not run anywhere) | | |
| D31 | An m17.3 save loaded | not specified | not specified (source: gap-audit section C, not run anywhere) | not specified (source: gap-audit section C, not run anywhere) | | |
| D32 | A second phone after the start card | not specified | not specified (source: gap-audit section C, not run anywhere) | not specified (source: gap-audit section C, not run anywhere) | | |

## Notes

- Protocol version is 1 everywhere, so the version-mismatch message cannot be device-tested yet (covered by unit or widget tests).
- Drop and discovery rows are skipped on this PC's sandboxed shell (flutter tool crash, `docs/dev-tools.md:403`); run from a terminal tab.
- Record each run in the run log at the bottom of the plan, with the build number.
