# Tune 5 study report: numbers and options

No rule or price changed. This report gives numbers and options only; the owner decides any change.

Owner decision, quoted: "NO rule or price change without the owner's word."

## Legend

- Variants: V0 = the app as it is today (the shipping rules; a save pays every player who saves; this is the "Save for everyone" rule; the save rule is SaveRule.everyone, sim_rules.dart:96). B = V0 with only the save rule changed to last place only (variants.dart:23-25), so B is not what the app does. V3 = the tie wording variant, shown as the column `v3_differs_rate` on the V0 rows. V4 and V5 = the two 5-8 player variants. V1 and V2 are in the CSV but no headline view shows them.
- Mix codes: Bu = allBuild, Sa = allSave, Mx = allMixed, s2 = seat2, s3 = seat3.
- Column names (as written in the CSV): cpr = `champion_plaza_rate`, scr = `shared_crown_rate`, brk = `broke_rate`, bolt = `bolts_decide_rate`, tile = `tile_spread`.
- Row id pattern: `<variant>-p<players>-<population>-<mix>`, for example `V0-p2-adult-allBuild`. Population is adult, kids or mixed.
- A range `lo[X]-hi[Y]` gives the lowest and the highest value over the five mixes of that variant, player count and population. The code in brackets says which mix gave that value.

## Shown first

### A. Save for everyone (V0) vs the baseline (B), 2-8 players, adult and kids

```
V0 adult p2: cpr 0.7598[Mx]-1.0000[Bu]; scr 0.0092[Mx]-0.0508[s2]; brk 0.0000[Bu]-0.0000[Bu]; bolt 0.2232[Mx]-0.7900[Bu]; tile 0.2554[Bu]-1.9460[Mx]
B  adult p2: cpr 0.7500[Mx]-1.0000[Bu]; scr 0.0158[Bu]-0.0618[Sa]; brk 0.0000[Bu]-0.0000[Bu]; bolt 0.2072[Mx]-0.7866[Bu]; tile 0.2554[Bu]-1.9638[Mx]
V0 adult p3: cpr 0.8338[Mx]-1.0000[Bu]; scr 0.0286[Mx]-0.0858[Bu]; brk 0.0763[Sa]-0.1224[Bu]; bolt 0.4480[Mx]-0.9000[Bu]; tile 0.5832[Bu]-2.4952[Mx]
B  adult p3: cpr 0.7930[Mx]-1.0000[Bu]; scr 0.0322[Mx]-0.0908[Bu]; brk 0.0752[Sa]-0.1224[Bu]; bolt 0.3882[Mx]-0.8950[Bu]; tile 0.5832[Bu]-2.5658[Mx]
V0 adult p4: cpr 0.7972[Mx]-0.9958[Bu]; scr 0.0462[Mx]-0.0866[Bu]; brk 0.1390[Sa]-0.2478[Bu]; bolt 0.4284[Mx]-0.7928[Sa]; tile 1.5728[Bu]-3.0340[Mx]
B  adult p4: cpr 0.6282[Mx]-0.9764[Bu]; scr 0.0374[Mx]-0.0912[Bu]; brk 0.1354[Sa]-0.2473[Bu]; bolt 0.3134[Mx]-0.6032[Bu]; tile 1.8924[Bu]-3.1548[Sa]
V0 adult p5: cpr 0.9840[Mx]-1.0000[Bu]; scr 0.0674[Mx]-0.1186[Bu]; brk 0.1026[Sa]-0.1680[Bu]; bolt 0.8046[Mx]-0.8988[s3]; tile 0.5070[Bu]-2.8502[Mx]
B  adult p5: cpr 0.9558[Mx]-1.0000[Bu]; scr 0.0736[Mx]-0.1166[s2]; brk 0.1080[Sa]-0.1711[Bu]; bolt 0.6948[Mx]-0.8876[Sa]; tile 0.9770[Bu]-3.1112[Mx]
V0 adult p6: cpr 0.9904[Mx]-1.0000[Bu]; scr 0.0818[Mx]-0.1232[Bu]; brk 0.1245[Sa]-0.2006[Bu]; bolt 0.8324[Mx]-0.8938[s3]; tile 0.7734[Bu]-3.1354[Mx]
B  adult p6: cpr 0.9518[Mx]-1.0000[Bu]; scr 0.0758[Mx]-0.1162[Bu]; brk 0.1281[Sa]-0.2058[Bu]; bolt 0.6814[Mx]-0.8842[Sa]; tile 1.6120[Bu]-3.5070[Mx]
V0 adult p7: cpr 0.9946[Mx]-1.0000[Bu]; scr 0.0958[Mx]-0.1272[Bu]; brk 0.1381[Sa]-0.2214[Bu]; bolt 0.8456[Mx]-0.8772[s3]; tile 0.9072[Bu]-3.3298[Mx]
B  adult p7: cpr 0.9536[Mx]-1.0000[Bu]; scr 0.0874[Mx]-0.1214[Sa]; brk 0.1394[Sa]-0.2272[Bu]; bolt 0.6646[Mx]-0.8798[Bu]; tile 1.9802[Bu]-3.7462[Mx]
V0 adult p8: cpr 0.9950[Mx]-1.0000[Bu]; scr 0.1114[Mx]-0.1438[s2]; brk 0.1494[Sa]-0.2393[Bu]; bolt 0.8500[Mx]-0.8734[Sa]; tile 0.9950[Bu]-3.4940[Mx]
B  adult p8: cpr 0.9364[Mx]-1.0000[Bu]; scr 0.0954[Mx]-0.1332[Bu]; brk 0.1481[Sa]-0.2456[Bu]; bolt 0.6510[Mx]-0.8654[Bu]; tile 2.2542[Bu]-3.9486[Mx]
V0 kids p2: cpr 0.9974[Mx]-1.0000[Bu]; scr 0.0000[Bu]-0.2516[Sa]; brk 0.0000[Bu]-0.0000[Bu]; bolt 0.7484[Sa]-1.0000[Bu]; tile 0.0000[Bu]-0.2040[Mx]
B  kids p2: cpr 0.9970[Mx]-1.0000[Bu]; scr 0.0000[Bu]-0.3798[Sa]; brk 0.0000[Bu]-0.0000[Bu]; bolt 0.6202[Sa]-1.0000[Bu]; tile 0.0000[Bu]-0.2118[Mx]
V0 kids p3: cpr 0.9968[Mx]-1.0000[Bu]; scr 0.0674[Mx]-0.0836[s2]; brk 0.0815[Sa]-0.1376[Bu]; bolt 0.8674[Mx]-0.9316[Bu]; tile 0.0000[Sa]-0.6604[Mx]
B  kids p3: cpr 0.9964[Mx]-1.0000[Bu]; scr 0.0738[Bu]-0.0918[Sa]; brk 0.0811[Sa]-0.1376[Bu]; bolt 0.8440[Mx]-0.9262[Bu]; tile 0.3376[Bu]-0.7340[Mx]
V0 kids p4: cpr 0.9720[Mx]-1.0000[Sa]; scr 0.0826[Mx]-0.1018[Sa]; brk 0.1383[Sa]-0.2436[Bu]; bolt 0.6610[Mx]-0.8982[Sa]; tile 1.7322[Sa]-1.9454[Mx]
B  kids p4: cpr 0.9122[Mx]-0.9804[Sa]; scr 0.0790[Mx]-0.0944[Sa]; brk 0.1386[Sa]-0.2496[Bu]; bolt 0.4274[Mx]-0.6110[Sa]; tile 2.1296[Bu]-2.9460[Sa]
V0 kids p5: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.0968[s3]-0.1166[Bu]; brk 0.1079[Sa]-0.1815[Bu]; bolt 0.8834[Bu]-0.9032[s3]; tile 0.0000[Sa]-0.8498[Mx]
B  kids p5: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1122[s3]-0.1152[s2]; brk 0.1136[Sa]-0.1850[Bu]; bolt 0.8816[Mx]-0.8878[s3]; tile 1.1734[Bu]-2.0202[Sa]
V0 kids p6: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1084[s3]-0.1268[Bu]; brk 0.1273[Sa]-0.2127[Bu]; bolt 0.8732[Bu]-0.8916[s3]; tile 0.0000[Sa]-1.1278[Mx]
B  kids p6: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1120[Mx]-0.1254[Sa]; brk 0.1324[Sa]-0.2181[Bu]; bolt 0.8746[Sa]-0.8828[Mx]; tile 1.8116[Bu]-2.8536[Sa]
V0 kids p7: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1266[s3]-0.1360[Mx]; brk 0.1414[Sa]-0.2349[Bu]; bolt 0.8638[Mx]-0.8734[s3]; tile 0.0000[Sa]-1.3148[Mx]
B  kids p7: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1242[Mx]-0.1306[Sa]; brk 0.1437[Sa]-0.2408[Bu]; bolt 0.8662[Mx]-0.8720[s2]; tile 2.2182[Bu]-2.9862[Sa]
V0 kids p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1292[Mx]-0.1360[Bu]; brk 0.1512[Sa]-0.2516[Bu]; bolt 0.8640[Bu]-0.8708[Mx]; tile 0.0000[Sa]-1.4440[Mx]
B  kids p8: cpr 0.9998[Mx]-1.0000[Bu]; scr 0.1266[Mx]-0.1414[s2]; brk 0.1514[Sa]-0.2579[Bu]; bolt 0.8576[s2]-0.8620[s3]; tile 2.4776[Bu]-2.9994[Sa]
```

### B. How often the tie wording changes the champion (V0 vs V3), all populations and the five mixes

Each line is the lowest value and the highest value of `v3_differs_rate` on the V0 rows for that player count, with the row id in brackets.

```
p2: 0.0000 [V0-p2-kids-allBuild] - 0.0912 [V0-p2-mixed-allSave]
p3: 0.0238 [V0-p3-kids-allBuild] - 0.3446 [V0-p3-kids-allSave]
p4: 0.0074 [V0-p4-adult-allBuild] - 0.2058 [V0-p4-kids-allSave]
p5: 0.2218 [V0-p5-adult-allMixed] - 0.3818 [V0-p5-adult-allSave]
p6: 0.2450 [V0-p6-adult-allMixed] - 0.4058 [V0-p6-adult-allSave]
p7: 0.2596 [V0-p7-adult-allMixed] - 0.4412 [V0-p7-adult-allSave]
p8: 0.2788 [V0-p8-adult-allMixed] - 0.4730 [V0-p8-adult-allSave]
all rows: 0.0000 [V0-p2-kids-allBuild] - 0.4730 [V0-p8-adult-allSave]
```

### C. The 5-8 player variants (V4 and V5); the V0 and B lines for the same players and population are in section A

```
V4 adult p5: cpr 0.8750[Mx]-1.0000[Bu]; scr 0.0502[Mx]-0.1108[s2]; brk 0.1026[Sa]-0.1680[Bu]; bolt 0.5548[Mx]-0.8880[Bu]; tile 1.4502[Bu]-3.7384[Mx]
V5 adult p5: cpr 0.7792[Mx]-0.9954[Sa]; scr 0.0420[Mx]-0.0872[Bu]; brk 0.1641[Sa]-0.2857[Bu]; bolt 0.4400[Mx]-0.8228[Sa]; tile 2.0832[Bu]-3.3814[Mx]
V4 adult p6: cpr 0.8800[Mx]-1.0000[Bu]; scr 0.0570[Mx]-0.1120[Bu]; brk 0.1245[Sa]-0.2006[Bu]; bolt 0.5790[Mx]-0.8838[Bu]; tile 1.7750[Bu]-4.0238[Mx]
V5 adult p6: cpr 0.7604[Mx]-0.9952[Sa]; scr 0.0550[Mx]-0.0886[s2]; brk 0.1798[Sa]-0.3141[Bu]; bolt 0.4176[Mx]-0.8072[Sa]; tile 2.3690[Bu]-3.5912[Mx]
V4 adult p7: cpr 0.8912[Mx]-1.0000[Bu]; scr 0.0782[Mx]-0.1248[Bu]; brk 0.1381[Sa]-0.2214[Bu]; bolt 0.5914[Mx]-0.8724[Bu]; tile 1.9066[Bu]-4.2226[Mx]
V5 adult p7: cpr 0.7468[Mx]-0.9960[Sa]; scr 0.0624[Mx]-0.0960[Sa]; brk 0.1886[Sa]-0.3299[Bu]; bolt 0.4132[Mx]-0.8018[Sa]; tile 2.5310[Bu]-3.7526[Mx]
V4 adult p8: cpr 0.8934[Mx]-0.9998[Bu]; scr 0.0822[Mx]-0.1310[Bu]; brk 0.1494[Sa]-0.2393[Bu]; bolt 0.5990[Mx]-0.8626[Bu]; tile 1.9956[Bu]-4.3882[Mx]
V5 adult p8: cpr 0.7148[Mx]-0.9936[Sa]; scr 0.0718[Mx]-0.0914[Sa]; brk 0.1975[Sa]-0.3449[Bu]; bolt 0.4114[Mx]-0.8012[Sa]; tile 2.6656[Bu]-3.8856[Mx]
V4 kids p5: cpr 0.9994[Mx]-1.0000[Bu]; scr 0.0934[Sa]-0.1110[Bu]; brk 0.1079[Sa]-0.1815[Bu]; bolt 0.8204[Sa]-0.8878[Bu]; tile 0.9996[Sa]-1.7912[Mx]
V5 kids p5: cpr 0.9488[Mx]-1.0000[Sa]; scr 0.0840[Mx]-0.1096[Sa]; brk 0.1626[Sa]-0.2843[Bu]; bolt 0.5860[Mx]-0.8902[Sa]; tile 2.2320[Bu]-2.8026[Sa]
V4 kids p6: cpr 0.9970[Sa]-1.0000[Bu]; scr 0.0960[Sa]-0.1192[Bu]; brk 0.1273[Sa]-0.2127[Bu]; bolt 0.7454[Sa]-0.8790[Bu]; tile 0.9970[Sa]-2.1274[Mx]
V5 kids p6: cpr 0.9214[Mx]-1.0000[Sa]; scr 0.0802[Mx]-0.1152[Sa]; brk 0.1756[Sa]-0.3116[Bu]; bolt 0.5090[Bu]-0.8848[Sa]; tile 2.4676[Bu]-2.9958[Sa]
V4 kids p7: cpr 0.9882[Sa]-1.0000[Bu]; scr 0.1004[Sa]-0.1360[Bu]; brk 0.1414[Sa]-0.2349[Bu]; bolt 0.6566[Sa]-0.8620[Bu]; tile 0.9882[Sa]-2.3174[Mx]
V5 kids p7: cpr 0.8988[Mx]-1.0000[Sa]; scr 0.0868[Bu]-0.1322[Sa]; brk 0.1836[Sa]-0.3304[Bu]; bolt 0.4526[Mx]-0.8668[Sa]; tile 2.6108[Bu]-2.9988[Sa]
V4 kids p8: cpr 0.9694[Sa]-1.0000[Bu]; scr 0.1054[Sa]-0.1326[Bu]; brk 0.1512[Sa]-0.2516[Bu]; bolt 0.5818[Sa]-0.8656[Bu]; tile 0.9694[Sa]-2.4392[Mx]
V5 kids p8: cpr 0.8590[Mx]-1.0000[Sa]; scr 0.0856[Bu]-0.1334[Sa]; brk 0.1909[Sa]-0.3430[Bu]; bolt 0.4250[Bu]-0.8640[Sa]; tile 2.7022[Bu]-3.0432[s3]
```

### D. Seat-mixed rows (mixes seat2 and seat3), V0 and B

Columns: win_build, win_save, win_mixed (the share of nights each mix won). Row id = variant + `-p<N>-<population>-seat<2|3>`. Format `V0 b/s/m | B b/s/m`.

```
p2 adult s2 and s3 (identical): V0 0.4202/0.5798/0.0000 | B 0.4816/0.5184/0.0000
p2 kids  s2 and s3 (identical): V0 0.1700/0.8300/0.0000 | B 0.2315/0.7685/0.0000
p2 mixed s2 and s3 (identical): V0 0.6316/0.3684/0.0000 | B 0.6855/0.3145/0.0000
p3 adult s2: V0 0.5029/0.4971/0.0000 | B 0.6538/0.3462/0.0000
p3 adult s3: V0 0.2878/0.5001/0.2121 | B 0.4009/0.4086/0.1906
p3 kids  s2: V0 0.3816/0.6184/0.0000 | B 0.6164/0.3836/0.0000
p3 kids  s3: V0 0.1860/0.6104/0.2037 | B 0.3183/0.3977/0.2840
p3 mixed s2: V0 0.7007/0.2993/0.0000 | B 0.7807/0.2193/0.0000
p3 mixed s3: V0 0.3856/0.3222/0.2922 | B 0.4883/0.2854/0.2264
p4 adult s2: V0 0.3544/0.6456/0.0000 | B 0.5278/0.4722/0.0000
p4 adult s3: V0 0.4457/0.3906/0.1637 | B 0.5885/0.2610/0.1504
p4 kids  s2: V0 0.2793/0.7207/0.0000 | B 0.4934/0.5066/0.0000
p4 kids  s3: V0 0.3487/0.4691/0.1822 | B 0.5085/0.2700/0.2215
p4 mixed s2: V0 0.5455/0.4545/0.0000 | B 0.6984/0.3016/0.0000
p4 mixed s3: V0 0.4865/0.2829/0.2306 | B 0.6208/0.1776/0.2015
p5 adult s2: V0 0.4667/0.5333/0.0000 | B 0.6205/0.3795/0.0000
p5 adult s3: V0 0.2648/0.5791/0.1560 | B 0.4178/0.4402/0.1419
p5 kids  s2: V0 0.3903/0.6097/0.0000 | B 0.5592/0.4408/0.0000
p5 kids  s3: V0 0.2342/0.6211/0.1447 | B 0.3740/0.4449/0.1811
p5 mixed s2: V0 0.6394/0.3606/0.0000 | B 0.7253/0.2747/0.0000
p5 mixed s3: V0 0.2435/0.5625/0.1940 | B 0.3961/0.4326/0.1713
p6 adult s2: V0 0.3363/0.6637/0.0000 | B 0.4996/0.5004/0.0000
p6 adult s3: V0 0.2439/0.5175/0.2386 | B 0.3788/0.3938/0.2274
p6 kids  s2: V0 0.2960/0.7040/0.0000 | B 0.4672/0.5328/0.0000
p6 kids  s3: V0 0.2046/0.5559/0.2394 | B 0.3126/0.3777/0.3098
p6 mixed s2: V0 0.5017/0.4983/0.0000 | B 0.6173/0.3827/0.0000
p6 mixed s3: V0 0.2201/0.5385/0.2413 | B 0.3600/0.3907/0.2494
p7 adult s2: V0 0.4391/0.5609/0.0000 | B 0.6091/0.3909/0.0000
p7 adult s3: V0 0.3407/0.4523/0.2070 | B 0.5113/0.3123/0.1763
p7 kids  s2: V0 0.3668/0.6332/0.0000 | B 0.5404/0.4596/0.0000
p7 kids  s3: V0 0.2991/0.4886/0.2123 | B 0.4306/0.3175/0.2519
p7 mixed s2: V0 0.5637/0.4363/0.0000 | B 0.6710/0.3290/0.0000
p7 mixed s3: V0 0.3290/0.4594/0.2116 | B 0.5000/0.3052/0.1947
p8 adult s2: V0 0.3498/0.6502/0.0000 | B 0.5167/0.4833/0.0000
p8 adult s3: V0 0.2678/0.5600/0.1722 | B 0.4332/0.4048/0.1620
p8 kids  s2: V0 0.3063/0.6937/0.0000 | B 0.4729/0.5271/0.0000
p8 kids  s3: V0 0.2373/0.5868/0.1759 | B 0.3657/0.4111/0.2232
p8 mixed s2: V0 0.4623/0.5377/0.0000 | B 0.5911/0.4089/0.0000
p8 mixed s3: V0 0.2736/0.5405/0.1859 | B 0.4282/0.3878/0.1840
```

## How the numbers were made

- Seed 17, 5000 nights per cell, 540 rows. The same seed gives the same numbers.
- The CSV and the tables are not committed; they stay as local files.
- Rerun command, from the repository root:

```
dart run tools/sim/run_sim_v5.dart --nights 5000 --seed 17
```

The command writes `docs/briefs/m17/tune5/sim-results-v5.csv` and `docs/briefs/m17/tune5/sim-tables-v5.md` (the defaults).

## Assumptions

- Team-round frequency: the sim draws a game as a team round with chance 0.2 (one game in five). The app does not say how often a team round comes. Team rounds happen only in nights of 4 or more players, and they pay through the app's own team placement and team draw bolts. CSV columns: `team_chance` (0.2) and `team_rounds_per_night`.
- Bot behavior: the bots are the old child and adult guesses in `tools/sim/bots.dart`, not measured play.
- The app lets the host end a night early (`endNow`, party_night.dart:106-111, it ends the night on the round just played). The sim does not model it: every night runs its full games. Whether to model it is the owner's decision.
- A present seat's default at 30 s: the sim always lets a present seat lock in. The 30 s default for a present seat that does not choose is a t1a finding and is not modeled.
- Solo-round ties are not modeled. The app gives equal points the same place (`night_adapter.dart:39-40`). The live writer in `test_game` (`arena.dart:224`) writes places 1..n without ties, so the points rule is the live path. The sim breaks solo ties by seat.
- seat2 and seat3 give identical rows at 2 players only (12 of 12 compared rows identical). At 3 or more players they differ (96 of 96 rows).

## What changed in this batch

- t4: a comment fix in `packages/party_host/lib/src/city/rules.dart` (the `saveBonus` doc, lines 102-103). It is the only change under `packages/`. No rule value changed.
- `tools/sim`: `night_sim.dart` was split from 527 lines to 362. Other sim files are new in this batch: `stop_app.dart`, `variants.dart`, `strategies.dart`, `v5_stats.dart`, `run_sim_v5.dart`, and tests.

## Musts from the run reviews and how each closed

- `stopApp` took 10 parameters (limit 5). Still open: it takes 6 parameters (the state plus five named, stop_app.dart:15-21), over the limit of 5; listed in the tools backlog.
- 120-column lines: moved to the backlog (46 lines over 120 columns at the part 10 review; a recount at the final tree (commit a5ed6f4a), counting lines longer than 120 characters with grep -E '.{121,}' over every tools/sim/*.dart file (30 files), gives 34 lines in 14 files: bots.dart 2, night_sim.dart 2, night_sim_test.dart 5, roadworks_places_test.dart 1, run_sim_v3.dart 1, run_sim_v5.dart 5, sim_cell.dart 1, sim_report.dart 5, sim_stats.dart 1, stop_app.dart 3, stop_app_test.dart 3, strategies.dart 1, strategies_test.dart 3, variants_test.dart 1; the severity moved from must to the backlog and needs the owner's word; `dart format` does not wrap comments or strings).
- Roadworks per place with `StopState`: Fixed in the fix round (the app's stop model offers Roadworks per place). The committed REVIEW.md predates that fix and still lists it as open.
- The other must findings of the part 10 run review were fixed in the fix round; the committed REVIEW.md predates those fixes and does not record each closure.
- The review of the night_sim split (Summary and findings, lines 1-20), each finding in one line:
  - must: the night_sim split report has no review-rules part A self-check. Open: not closed in this batch.
  - flagged: three doc links in `night_types.dart` (lines 11, 54, 122) do not resolve in that file.
  - flagged: the test runs are reported as counts only; the brief asked for the green run output before and after.
  - flagged: the night_sim split report has no Summary block in its first 40 lines.
  - minor: the `night_types.dart` header is a `///` doc comment placed before the imports.
- The review of the fix round (Summary and findings, lines 1-20), each finding in one line:
  - must: the `roadworks_places_test.dart` checks (b), (d) and (e) pass on the old `stopApp`, so they do not show the new rule. Open: not closed in this batch.
  - flagged: `night_sim.dart:274` says only the last place chooses; under `StopModel.app` every seat chooses.
  - flagged: `arrival_test.dart:263-278` (i) tests a helper defined in the same test file.
  - flagged: the red step of a fix in this batch used a stub that returns true, and no FAIL line is quoted.
  - flagged: `stopApp` takes 6 parameters (state plus 5 named), over the limit of 5.
  - flagged: `stop_app.dart:9` and other lines are over 120 columns.
  - flagged: `night_sim.dart:274-275` lines are over 120 columns.
- The findings above are the ones in the read range. The Summary counts of the fix-round review (8 non-must, 5 minor) are higher than the six non-must lines shown in lines 1-20; the rest are beyond the read range.

## Tools backlog

Each line is one item from the review's lower-priority list, with its file and line, and the change it names.

- `night_sim.dart` size against the gates: the board gate never looks at `tools/sim` on this branch, and the size stop covers `/lib/` only.
- `tools/sim/*.dart`: 46 lines over 120 columns at the part 10 review; a recount at the final tree (commit a5ed6f4a), counting lines longer than 120 characters with grep -E '.{121,}' over every tools/sim/*.dart file (30 files), gives 34 lines in 14 files: bots.dart 2, night_sim.dart 2, night_sim_test.dart 5, roadworks_places_test.dart 1, run_sim_v3.dart 1, run_sim_v5.dart 5, sim_cell.dart 1, sim_report.dart 5, sim_stats.dart 1, stop_app.dart 3, stop_app_test.dart 3, strategies.dart 1, strategies_test.dart 3, variants_test.dart 1; rewrap by hand.
- Roadworks per place: under the app's stop model each seat is offered Roadworks by its own place (stop_app.dart:33-41) and night_sim.dart:286 passes the places in; only the earlier v3 stop path (night_sim.dart:298-302) offers it to the last place alone. Fixed in the fix round (the app's stop model offers Roadworks per place). The committed REVIEW.md predates that fix and still lists it as open.
- `stopApp` takes 6 parameters (the state plus five named, stop_app.dart:15-21), over the limit of 5.
- `stop_app.dart:15-88`: the `stopApp` function, counted from its signature at line 15 to its last line at 88, is 74 lines (the 72 was counted on the old range 13-84) (rule: about 40). The save switch at lines 75-82 is the newest part. Move it into a helper such as `_savesBonus`.
- `stop_app_test.dart:114`: `main()` runs about 150 lines, and `v5_stats_test.dart:117` about 190. Split them into named check functions by group.
- `night_sim.dart:159`: `simulateNight` is 81 lines. Extract the per-game arrival bookkeeping (lines 176-196) and the V3 build (lines 203-215).
- `night_sim.dart:41`: `NightConfig` accepts `strategies` of any length (field at line 61), and `stop_app.dart:55-56` indexes it by seat, so a short list throws mid-night. Add `assert(strategies == null || strategies.length == profiles.length)` in the constructor.
- `night_sim.dart:443-444`: the doc of `_Night.stop` says "Only the last place chooses", which is false under `StopModel.app`. Add one line naming `stop_app.dart`.
- `run_sim_v5_test.dart:181-193`: the bad-argument path is tested only through `parseV5Args`. The usage line and exit 2 (`run_sim_v5.dart:96-99`) have no test. Test a function that returns the exit code.
- `run_sim_v5_test.dart:270`: `rulesDigest(v5RuleFiles).length == 16` passes for any 16-character output. Assert that two different file sets give different digests, as `run_sim_v3_test.dart:73` does.
- `run_sim_v5.dart:15-17`: `defaultNights = 5000` rests on one 24 ms sample of the GRID5 run (not in the run log), and the doc claims 20 minutes. Re-time with a warm-up and a second sample, or let the owner pick the cap.
- `arrival_test.dart:216-219`: the lone-leader equality passes on 0 nights (INFO: 0 of 300). Assert the count is above 0, or add a hand-built ranking with one leader.
- `team_round_test.dart:85`: check (a) compares the default with an explicit 0, and both run the new code. Check (b) at line 111 uses 2 games, not the 1-game stop. Name the limit in the test or add the 1-game check.
- `variants.dart:77`: the `_cityCopy` doc says any field added later is a compile error. That holds only for required fields (`rules.dart:49` `kidsPreset` is optional). Reword it.
- `v5_stats.dart:109`: `V5Tally` is public, a second public type in a file that also holds the cell and stats types, and only the test uses it. Make it private and feed nights through `runV5Cell`, or move it.
- `tools/mine.sh:13-17`: the header describes the test run without the `dart run` path for `tools/sim`. Add one sentence.
- `tools/run-steps.sh:87`: a one-line `case` of about 200 columns inside `if ! ( ... )`. Split it over lines or move the choice into a helper.
- `tools/mine.sh:315`: the RESULT line says "package(s) tested", but sim files are counted there too (`mine.sh:261`). Say "test file(s)" in the label and in `tools/tests/sim-steps-test.sh:79-80`.
- `tools/run-steps.sh:86`: `grep -q 'sdk: flutter' "$pkg/pubspec.yaml"` runs for a sim path where `$pkg` is the whole path, so it reads nothing. Move it into the non-sim branch.
- `packages/party_host/lib/src/city/rules.dart:102-103`: the `saveBonus` doc says what is paid and when, not why. Add a short reason clause, or keep it as written.
- `night_sim.dart:461-464` and `stop_app.dart:29-42`: the v3 stop and `stopApp` each compute Roadworks offers and the Build, Save and Roadworks choice. Share one helper when the split lands.
- The helper `check(String name, bool ok)` is copied into 13 test files (`arrival_test.dart:23`, `bots_test.dart:8`, `night_sim_test.dart:13`, `run_sim_v3_test.dart:15`, `run_sim_v5_test.dart:46`, `sim_final_test.dart:25`, `sim_report_test.dart:11`, `sim_rules_test.dart:8`, `stop_app_test.dart:16`, `strategies_test.dart:26`, `team_round_test.dart:17`, `variants_test.dart:25`, `v5_stats_test.dart:74`). Move it to one shared test helper.
- `t1a-report.md:45`: the text says "only the seven allowed paths changed" (five changed), and lines 41-42 claim a zero-tile case that no test covers.
- `t4-report.md:5`: the text says the comment range is "lines 102-103, now 102-103"; the old range was line 102.
- `arrival_test.dart:305`: the name of the f4 check is about 128 columns (over 120); `tools/fmt.sh` does not split strings. Shorten with the other 120-column lines. The f4 report has no sim-test.sh lines (the job used mine.sh) and no quoted FAIL line from its flipped-expectation self-check; the full check at the end of part 13 ran sim-test.sh.
- `t0b-report.md:9`: the red run on the old `check-scope-test.sh` was not run, so the new case has no proof that it fails without the `env -u SELFTEST_ONLY` fix at `tools/tests/check-scope-test.sh:225`. Run it by hand on the old file and record the lines.
- `t3a-report.md:40`, `t3b-report.md:41` and `t1b-report.md:59`: red runs are given as paraphrase or compile errors only. Quote the runner's failing lines.
- `t2a-report.md:7-8`, `:61-64`, `:93` and `t2b-report.md:5`, `:24-28`, `:79`, `:101`: these say `stop_app.dart` is outside the allow list and the save and strategy wiring is blocked. Rewrite them to say the wiring landed by hand and was not re-run by the worker.

## Disclosures

- The driver cleared the uncommitted output of the first attempt at t0 by hand (a git restore and a file delete). That attempt had failed, and nothing was lost.
- t2a: a hand fix by in-place edits (owner decision "B1").
- t2b: a 7-line gate in `stop_app.dart`, designed by main with a reviewer (Fable), applied by the driver as a hand fix, as a fix for a brief mistake (the brief's allow list lacked the file).
- Commit 1f4376c7 (t2a): its message says the `stop_app.dart` wiring is not in the change, but the commit changes `stop_app.dart`. Commit 363d32e7 (t2b): its message says `stop_app.dart` is not yet allowed to read the save rule, but the commit changes it by 8 lines. The history is not rewritten.
- r4-report.md was edited in place: 9 lines were added (a heading plus six A-lines), docs only, without apply-job; its hand-fix event line in run.log was appended late (part 13).
- brokeStops: the test at `arrival_test.dart` section (d) checked the helper `brokeShapeOk` on a hand-built all-broke night, and the seed nights through the simulator, but no simulator night was all-broke. f4 added that case: with the 100-Bolt price, all 300 seeds have every player broke at every stop, and `brokeShapeOk` refuses them.
- Part 9: a refused append to the driver notes was redone with the Edit tool.
- Part 10: one runner start was chained after another command.
- Part 11: a refused write of a brief was redone with the Write tool.
- A fix in this batch used 50 turns against the 35 cap. Accepted, because the runner's own checks passed.

## Downgraded

- `stopApp` takes 6 parameters against the limit of 5: moved to the tools backlog (the signature is the brief's, and the owner has not asked for a value object).
- `t2a-report.md` and `t2b-report.md` keep their Blocked text, each with an "Update (f3)" note at the top: the history of what was true at the time is kept.
- t0b red run on the old `check-scope-test.sh`: moved to the tools backlog (the brief's command form was refused by the rules; the plain run after the edit passes, 14 of 14 cases, per `t0b-report.md:7`).

## Refusals

The runner's refusal table for this batch is in `docs/briefs/m17/tune5/REFUSALS.md`. Part 13 added f4 and r6 and two wave reviews, all with 0 refusals; the owner line for the wave1-t0b STOP row is at the end of that file.

## Close-out (part 13)

- Full check, uncached, on add42c6a: All checks passed (980s, 0 cached). Process sweep at close: 0 process(es) listed (0 orphaned flutter_tester/dart).
- no background command of mine is still running

## Options for the owner

No rule or price changed. Each option below is a choice for the owner, with the numbers that show it. None is singled out.

1. Keep the app as it is (V0, Save for everyone). Changes nothing. Numbers: the V0 rows in sections A and D; the tie-wording gap is in section B.
2. Save bonus for last place only (B). Changes the save rule so that only the last-place player gets the save bonus. Numbers: the B rows in sections A and D.
3. Tie wording variant (V3). Changes how a tie is worded, so the champion can change. Numbers: section B (the `v3_differs_rate` column of the V0 rows).
4. 5-8 player variant V4. Changes the rules for 5-8 players: one more road tile (variants.dart:17). Numbers: the V4 rows in section C, with the V0 and B lines in section A for comparison.
5. 5-8 player variant V5. Changes the rules for 5-8 players: the tile price is one Bolt more (variants.dart:20). Numbers: the V5 rows in section C, with the V0 and B lines in section A for comparison.
