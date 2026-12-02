# r1 numbers (seed 17, 5000 nights, 540 rows; source docs/briefs/m17/tune5/sim-results-v5.csv)

Cell name = row_id from the CSV column `row_id`, built as `<variant>-p<players>-<population>-<mix>`; column = CSV column. Mix codes: Bu = allBuild, Sa = allSave, Mx = allMixed, s2 = seat2, s3 = seat3. A range `lo[X]-hi[Y]` gives the lowest and the highest value over the five mixes of that variant, players and population; X and Y name the mixes (row_id = prefix + mix). Variants in the CSV: B, V0, V1, V2, V4, V5 (V3 is not a CSV variant: `v3_differs_rate` is a column of the V0 rows). Population "mixed" appears only in sections B and D. Columns: cpr = champion_plaza_rate, scr = shared_crown_rate, brk = broke_rate, bolt = bolts_decide_rate, tile = tile_spread.

## A. V0 vs B, 2-8 players, adult and kids (prefix e.g. `V0-p2-adult-`)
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

## B. `v3_differs_rate` of the V0 rows (tie wording changes the champion), all populations (adult, kids, mixed) and the five mixes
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

## C. V4 and V5 at 5-8 players (the V0 line of each players/population is in section A)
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

## D. Seat-mixed rows (mixes seat2, seat3), V0 and B: columns win_build, win_save, win_mixed. Row id = variant + `-p<N>-<population>-seat<2|3>`. Format `V0 b/s/m | B b/s/m`.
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
