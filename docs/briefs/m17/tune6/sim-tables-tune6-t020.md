# Tune6 study: night simulator tables

Seed 17, 5000 nights per cell, team chance 0.2.
Metrics: cpr = champion reaches the Plaza, scr = shared crowns, brk = broke rate (stops where a player could not afford a tile), bhd = bottom-half end distance (mean road tiles left to the Plaza for the bottom half at the end), cbk = comeback rate (nights where a bottom-half player after game 2 ends in the top half).
A range lo[X]-hi[Y] is the lowest and the highest value over the five seat mixes; the code says which mix gave it (Bu allBuild, Sa allSave, Mx allMixed, s2 seat2, s3 seat3). Shares are between 0 and 1.

## Ranges over the mixes

- V0 adult p5: cpr 0.9840[Mx]-1.0000[Bu]; scr 0.0674[Mx]-0.1186[Bu]; brk 0.1026[Sa]-0.1680[Bu]; bhd 1.0592[Bu]-2.6532[Mx]; cbk 0.5720[Bu]-0.8878[s2]
- V0 mixed p5: cpr 0.9956[Mx]-1.0000[Bu]; scr 0.0784[Mx]-0.1176[s2]; brk 0.1007[Sa]-0.1707[Bu]; bhd 1.0713[Bu]-2.3257[Mx]; cbk 0.4974[Bu]-0.9272[s2]
- V0 kids p5: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.0968[s3]-0.1166[Bu]; brk 0.1079[Sa]-0.1815[Bu]; bhd 0.0000[Sa]-1.3313[Mx]; cbk 0.4910[Bu]-0.9160[s3]
- V0 adult p6: cpr 0.9904[Mx]-1.0000[Bu]; scr 0.0818[Mx]-0.1232[Bu]; brk 0.1245[Sa]-0.2006[Bu]; bhd 1.0592[Bu]-2.5186[Mx]; cbk 0.6744[Bu]-0.9708[s2]
- V0 mixed p6: cpr 0.9980[Mx]-1.0000[Bu]; scr 0.0984[Mx]-0.1274[s2]; brk 0.1233[Sa]-0.2062[Bu]; bhd 1.0720[Bu]-2.0717[Sa]; cbk 0.5936[Bu]-0.9774[s2]
- V0 kids p6: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1084[s3]-0.1268[Bu]; brk 0.1273[Sa]-0.2127[Bu]; bhd 0.0000[Sa]-1.2738[Mx]; cbk 0.5998[Bu]-0.9678[s2]
- V0 adult p7: cpr 0.9946[Mx]-1.0000[Bu]; scr 0.0958[Mx]-0.1272[Bu]; brk 0.1381[Sa]-0.2214[Bu]; bhd 1.0461[Bu]-2.6631[Mx]; cbk 0.4912[Bu]-0.9254[s2]
- V0 mixed p7: cpr 0.9984[Mx]-1.0000[Bu]; scr 0.1050[Mx]-0.1306[Bu]; brk 0.1343[Sa]-0.2247[Bu]; bhd 1.0650[Bu]-2.2387[Mx]; cbk 0.3894[Bu]-0.9600[s2]
- V0 kids p7: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1266[s3]-0.1360[Mx]; brk 0.1414[Sa]-0.2349[Bu]; bhd 0.0000[Sa]-1.2663[Mx]; cbk 0.3518[Bu]-0.9170[s2]
- V0 adult p8: cpr 0.9950[Mx]-1.0000[Bu]; scr 0.1114[Mx]-0.1438[s2]; brk 0.1494[Sa]-0.2393[Bu]; bhd 1.0405[Bu]-2.5479[Mx]; cbk 0.5214[Bu]-0.9818[s2]
- V0 mixed p8: cpr 0.9996[Mx]-1.0000[Bu]; scr 0.1194[Mx]-0.1450[s2]; brk 0.1467[Sa]-0.2456[Bu]; bhd 1.0630[Bu]-2.1390[Sa]; cbk 0.4366[Bu]-0.9886[s2]
- V0 kids p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1292[Mx]-0.1360[Bu]; brk 0.1512[Sa]-0.2516[Bu]; bhd 0.0000[Sa]-1.2425[Mx]; cbk 0.4100[Bu]-0.9784[s2]
- V6 adult p5: cpr 0.9864[Mx]-1.0000[Bu]; scr 0.0744[Mx]-0.1158[Bu]; brk 0.0631[Sa]-0.1071[Bu]; bhd 1.0551[Bu]-2.6310[Mx]; cbk 0.5614[Bu]-0.9034[s2]
- V6 mixed p5: cpr 0.9990[Mx]-1.0000[Bu]; scr 0.0798[Mx]-0.1194[Bu]; brk 0.0630[Sa]-0.1103[Bu]; bhd 1.0767[Bu]-2.3390[Mx]; cbk 0.5276[Bu]-0.9246[s2]
- V6 kids p5: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.0982[s3]-0.1198[Sa]; brk 0.0692[Sa]-0.1206[Bu]; bhd 0.0000[Sa]-1.3776[Mx]; cbk 0.4756[Bu]-0.9072[s3]
- V6 adult p6: cpr 0.9940[Mx]-1.0000[Bu]; scr 0.0872[Mx]-0.1292[Bu]; brk 0.0588[Sa]-0.1019[Bu]; bhd 1.0558[Bu]-2.4425[Mx]; cbk 0.6246[Bu]-0.9756[s2]
- V6 mixed p6: cpr 0.9990[Mx]-1.0000[Bu]; scr 0.0996[Mx]-0.1302[Bu]; brk 0.0609[Sa]-0.1067[Bu]; bhd 1.0690[Bu]-2.1369[Mx]; cbk 0.5628[Bu]-0.9712[s2]
- V6 kids p6: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1108[s3]-0.1332[Bu]; brk 0.0632[Sa]-0.1111[Bu]; bhd 0.0000[Sa]-1.3697[Mx]; cbk 0.5596[Bu]-0.9688[s2]
- V6 adult p7: cpr 0.9964[Mx]-1.0000[Bu]; scr 0.1088[Mx]-0.1450[Bu]; brk 0.0547[Sa]-0.0948[Bu]; bhd 1.0386[Bu]-2.5028[Mx]; cbk 0.4842[Bu]-0.9454[s2]
- V6 mixed p7: cpr 0.9998[Mx]-1.0000[Bu]; scr 0.1096[Mx]-0.1348[s2]; brk 0.0553[Sa]-0.0971[Bu]; bhd 1.0585[Bu]-2.2623[Mx]; cbk 0.4826[Bu]-0.9478[s2]
- V6 kids p7: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1256[s2]-0.1354[Sa]; brk 0.0593[Sa]-0.1039[Bu]; bhd 0.0000[Sa]-1.3984[Mx]; cbk 0.4908[Bu]-0.9124[s2]
- V6 adult p8: cpr 0.9988[Mx]-1.0000[Bu]; scr 0.1128[Mx]-0.1510[Bu]; brk 0.0534[Sa]-0.0929[Bu]; bhd 1.0344[Bu]-2.4017[Mx]; cbk 0.5400[Bu]-0.9876[s2]
- V6 mixed p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1250[Mx]-0.1354[Bu]; brk 0.0551[Sa]-0.0972[Bu]; bhd 1.0556[Bu]-2.0961[Mx]; cbk 0.5390[Bu]-0.9880[s2]
- V6 kids p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1308[s3]-0.1474[Bu]; brk 0.0564[Sa]-0.0993[Bu]; bhd 0.0000[Sa]-1.4104[Mx]; cbk 0.5466[Bu]-0.9782[s2]
- V7 adult p5: cpr 0.9890[Mx]-1.0000[Bu]; scr 0.0870[Mx]-0.1258[Bu]; brk 0.0246[Sa]-0.0429[Bu]; bhd 1.0199[Bu]-2.5414[Mx]; cbk 0.3784[Bu]-0.8756[s2]
- V7 mixed p5: cpr 0.9996[Mx]-1.0000[Bu]; scr 0.0910[Mx]-0.1244[Sa]; brk 0.0247[Sa]-0.0432[Bu]; bhd 1.0475[Bu]-2.3425[Mx]; cbk 0.3276[Bu]-0.8828[s2]
- V7 kids p5: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.0984[s3]-0.1274[Sa]; brk 0.0290[Sa]-0.0495[Bu]; bhd 0.0000[Sa]-1.4472[Mx]; cbk 0.2476[Bu]-0.8668[s3]
- V7 adult p6: cpr 0.9958[Mx]-1.0000[Bu]; scr 0.0982[Mx]-0.1296[Bu]; brk 0.0268[Sa]-0.0470[Bu]; bhd 1.0366[Bu]-2.3888[Mx]; cbk 0.4308[Bu]-0.9626[s2]
- V7 mixed p6: cpr 0.9984[Mx]-1.0000[Bu]; scr 0.1028[Mx]-0.1344[Bu]; brk 0.0287[Sa]-0.0497[Bu]; bhd 1.0522[Bu]-2.1452[Mx]; cbk 0.3328[Bu]-0.9626[s2]
- V7 kids p6: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1100[s3]-0.1384[Sa]; brk 0.0294[Sa]-0.0507[Bu]; bhd 0.0000[Sa]-1.4593[Mx]; cbk 0.2752[Bu]-0.9566[s2]
- V7 adult p7: cpr 0.9980[Mx]-1.0000[Bu]; scr 0.1112[Mx]-0.1472[Bu]; brk 0.0268[Sa]-0.0461[Bu]; bhd 1.0241[Bu]-2.4834[Mx]; cbk 0.1822[Bu]-0.9140[s2]
- V7 mixed p7: cpr 0.9998[Mx]-1.0000[Bu]; scr 0.1152[Mx]-0.1498[s2]; brk 0.0269[Sa]-0.0461[Bu]; bhd 1.0473[Bu]-2.2422[Mx]; cbk 0.1884[Bu]-0.9050[s2]
- V7 kids p7: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1308[s3]-0.1554[Sa]; brk 0.0300[Sa]-0.0508[Bu]; bhd 0.0000[Sa]-1.4699[Mx]; cbk 0.1596[Bu]-0.8228[s2]
- V7 adult p8: cpr 0.9994[Mx]-1.0000[Bu]; scr 0.1216[Mx]-0.1612[Bu]; brk 0.0283[Sa]-0.0491[Bu]; bhd 1.0203[Bu]-2.3838[Mx]; cbk 0.2080[Bu]-0.9864[s2]
- V7 mixed p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1248[Mx]-0.1514[Sa]; brk 0.0297[Sa]-0.0515[Bu]; bhd 1.0474[Bu]-2.1343[Mx]; cbk 0.2020[Bu]-0.9866[s2]
- V7 kids p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1366[Mx]-0.1644[Sa]; brk 0.0305[Sa]-0.0522[Bu]; bhd 0.0000[Sa]-1.4989[Mx]; cbk 0.1916[Bu]-0.9652[s2]


## Paired differences V6 - V0

| row_id | row_id_v0 | d_cpr | d_scr | d_brk | d_bhd | d_cbk |
| --- | --- | --- | --- | --- | --- | --- |
| V6-p5-adult-allBuild | V0-p5-adult-allBuild | 0.0000 | -0.0028 | -0.0609 | -0.0040 | -0.0106 |
| V6-p5-adult-allSave | V0-p5-adult-allSave | 0.0000 | 0.0062 | -0.0396 | -0.0498 | -0.0012 |
| V6-p5-adult-allMixed | V0-p5-adult-allMixed | 0.0024 | 0.0070 | -0.0477 | -0.0222 | -0.0054 |
| V6-p5-adult-seat2 | V0-p5-adult-seat2 | 0.0000 | -0.0118 | -0.0520 | -0.0023 | 0.0156 |
| V6-p5-adult-seat3 | V0-p5-adult-seat3 | 0.0000 | -0.0056 | -0.0499 | 0.0567 | 0.0066 |
| V6-p5-mixed-allBuild | V0-p5-mixed-allBuild | 0.0000 | 0.0082 | -0.0604 | 0.0054 | 0.0302 |
| V6-p5-mixed-allSave | V0-p5-mixed-allSave | 0.0000 | 0.0048 | -0.0377 | -0.0628 | -0.0230 |
| V6-p5-mixed-allMixed | V0-p5-mixed-allMixed | 0.0034 | 0.0014 | -0.0524 | 0.0133 | 0.0124 |
| V6-p5-mixed-seat2 | V0-p5-mixed-seat2 | 0.0000 | -0.0058 | -0.0453 | -0.0976 | -0.0026 |
| V6-p5-mixed-seat3 | V0-p5-mixed-seat3 | 0.0000 | -0.0090 | -0.0483 | 0.1065 | 0.0110 |
| V6-p5-kids-allBuild | V0-p5-kids-allBuild | 0.0000 | -0.0040 | -0.0608 | 0.0000 | -0.0154 |
| V6-p5-kids-allSave | V0-p5-kids-allSave | 0.0000 | 0.0102 | -0.0386 | 0.0000 | -0.0636 |
| V6-p5-kids-allMixed | V0-p5-kids-allMixed | 0.0000 | -0.0148 | -0.0566 | 0.0463 | 0.0156 |
| V6-p5-kids-seat2 | V0-p5-kids-seat2 | 0.0000 | -0.0046 | -0.0518 | 0.0000 | 0.0008 |
| V6-p5-kids-seat3 | V0-p5-kids-seat3 | 0.0000 | 0.0014 | -0.0513 | 0.0645 | -0.0088 |
| V6-p6-adult-allBuild | V0-p6-adult-allBuild | 0.0000 | 0.0060 | -0.0988 | -0.0035 | -0.0498 |
| V6-p6-adult-allSave | V0-p6-adult-allSave | 0.0000 | 0.0154 | -0.0656 | -0.1170 | -0.0136 |
| V6-p6-adult-allMixed | V0-p6-adult-allMixed | 0.0036 | 0.0054 | -0.0777 | -0.0761 | 0.0012 |
| V6-p6-adult-seat2 | V0-p6-adult-seat2 | 0.0000 | 0.0014 | -0.0820 | -0.0354 | 0.0048 |
| V6-p6-adult-seat3 | V0-p6-adult-seat3 | 0.0000 | 0.0046 | -0.0802 | 0.0555 | 0.0136 |
| V6-p6-mixed-allBuild | V0-p6-mixed-allBuild | 0.0000 | 0.0048 | -0.0995 | -0.0030 | -0.0308 |
| V6-p6-mixed-allSave | V0-p6-mixed-allSave | 0.0000 | 0.0058 | -0.0624 | -0.0950 | -0.0492 |
| V6-p6-mixed-allMixed | V0-p6-mixed-allMixed | 0.0010 | 0.0012 | -0.0871 | 0.0878 | 0.0206 |
| V6-p6-mixed-seat2 | V0-p6-mixed-seat2 | 0.0000 | 0.0010 | -0.0732 | -0.1341 | -0.0062 |
| V6-p6-mixed-seat3 | V0-p6-mixed-seat3 | 0.0000 | 0.0076 | -0.0826 | 0.1736 | 0.0106 |
| V6-p6-kids-allBuild | V0-p6-kids-allBuild | 0.0000 | 0.0064 | -0.1016 | 0.0000 | -0.0402 |
| V6-p6-kids-allSave | V0-p6-kids-allSave | 0.0000 | 0.0092 | -0.0641 | 0.0000 | -0.0484 |
| V6-p6-kids-allMixed | V0-p6-kids-allMixed | 0.0000 | 0.0058 | -0.0958 | 0.0959 | 0.0146 |
| V6-p6-kids-seat2 | V0-p6-kids-seat2 | 0.0000 | 0.0034 | -0.0829 | 0.0000 | 0.0010 |
| V6-p6-kids-seat3 | V0-p6-kids-seat3 | 0.0000 | 0.0024 | -0.0868 | 0.0856 | 0.0002 |
| V6-p7-adult-allBuild | V0-p7-adult-allBuild | 0.0000 | 0.0178 | -0.1266 | -0.0075 | -0.0070 |
| V6-p7-adult-allSave | V0-p7-adult-allSave | 0.0000 | 0.0022 | -0.0835 | -0.1814 | 0.0994 |
| V6-p7-adult-allMixed | V0-p7-adult-allMixed | 0.0018 | 0.0130 | -0.0992 | -0.1602 | 0.0068 |
| V6-p7-adult-seat2 | V0-p7-adult-seat2 | 0.0000 | 0.0034 | -0.1085 | -0.0539 | 0.0200 |
| V6-p7-adult-seat3 | V0-p7-adult-seat3 | 0.0000 | 0.0074 | -0.1063 | 0.0678 | 0.0116 |
| V6-p7-mixed-allBuild | V0-p7-mixed-allBuild | 0.0000 | 0.0004 | -0.1275 | -0.0065 | 0.0932 |
| V6-p7-mixed-allSave | V0-p7-mixed-allSave | 0.0000 | 0.0082 | -0.0791 | -0.0993 | 0.1590 |
| V6-p7-mixed-allMixed | V0-p7-mixed-allMixed | 0.0014 | 0.0046 | -0.1095 | 0.0236 | 0.0006 |
| V6-p7-mixed-seat2 | V0-p7-mixed-seat2 | 0.0000 | 0.0094 | -0.0991 | -0.0904 | -0.0122 |
| V6-p7-mixed-seat3 | V0-p7-mixed-seat3 | 0.0000 | -0.0028 | -0.1079 | 0.1640 | -0.0170 |
| V6-p7-kids-allBuild | V0-p7-kids-allBuild | 0.0000 | 0.0002 | -0.1310 | 0.0000 | 0.1390 |
| V6-p7-kids-allSave | V0-p7-kids-allSave | 0.0000 | 0.0032 | -0.0821 | 0.0000 | 0.2220 |
| V6-p7-kids-allMixed | V0-p7-kids-allMixed | 0.0000 | -0.0090 | -0.1230 | 0.1321 | 0.0898 |
| V6-p7-kids-seat2 | V0-p7-kids-seat2 | 0.0000 | -0.0032 | -0.1104 | 0.0000 | -0.0046 |
| V6-p7-kids-seat3 | V0-p7-kids-seat3 | 0.0000 | 0.0042 | -0.1149 | 0.0840 | -0.0410 |
| V6-p8-adult-allBuild | V0-p8-adult-allBuild | 0.0000 | 0.0118 | -0.1464 | -0.0061 | 0.0186 |
| V6-p8-adult-allSave | V0-p8-adult-allSave | 0.0000 | 0.0018 | -0.0960 | -0.2364 | 0.0806 |
| V6-p8-adult-allMixed | V0-p8-adult-allMixed | 0.0038 | 0.0014 | -0.1154 | -0.1462 | -0.0012 |
| V6-p8-adult-seat2 | V0-p8-adult-seat2 | 0.0000 | -0.0064 | -0.1212 | -0.0732 | 0.0058 |
| V6-p8-adult-seat3 | V0-p8-adult-seat3 | 0.0000 | -0.0016 | -0.1202 | 0.1304 | 0.0100 |
| V6-p8-mixed-allBuild | V0-p8-mixed-allBuild | 0.0000 | -0.0090 | -0.1484 | -0.0074 | 0.1024 |
| V6-p8-mixed-allSave | V0-p8-mixed-allSave | 0.0000 | -0.0014 | -0.0917 | -0.1136 | 0.1568 |
| V6-p8-mixed-allMixed | V0-p8-mixed-allMixed | 0.0004 | 0.0056 | -0.1290 | 0.0507 | 0.0334 |
| V6-p8-mixed-seat2 | V0-p8-mixed-seat2 | 0.0000 | -0.0124 | -0.1130 | -0.0832 | -0.0006 |
| V6-p8-mixed-seat3 | V0-p8-mixed-seat3 | 0.0000 | -0.0170 | -0.1204 | 0.1801 | 0.0024 |
| V6-p8-kids-allBuild | V0-p8-kids-allBuild | 0.0000 | 0.0114 | -0.1522 | 0.0000 | 0.1366 |
| V6-p8-kids-allSave | V0-p8-kids-allSave | 0.0000 | 0.0064 | -0.0948 | 0.0000 | 0.2196 |
| V6-p8-kids-allMixed | V0-p8-kids-allMixed | 0.0000 | 0.0072 | -0.1434 | 0.1678 | 0.0984 |
| V6-p8-kids-seat2 | V0-p8-kids-seat2 | 0.0000 | -0.0030 | -0.1239 | 0.0000 | -0.0002 |
| V6-p8-kids-seat3 | V0-p8-kids-seat3 | 0.0000 | -0.0010 | -0.1288 | 0.1047 | -0.0116 |


## Paired differences V7 - V0

| row_id | row_id_v0 | d_cpr | d_scr | d_brk | d_bhd | d_cbk |
| --- | --- | --- | --- | --- | --- | --- |
| V7-p5-adult-allBuild | V0-p5-adult-allBuild | 0.0000 | 0.0072 | -0.1251 | -0.0393 | -0.1936 |
| V7-p5-adult-allSave | V0-p5-adult-allSave | 0.0000 | 0.0194 | -0.0780 | -0.1765 | -0.1402 |
| V7-p5-adult-allMixed | V0-p5-adult-allMixed | 0.0050 | 0.0196 | -0.0945 | -0.1119 | -0.0036 |
| V7-p5-adult-seat2 | V0-p5-adult-seat2 | 0.0000 | -0.0046 | -0.1070 | -0.0032 | -0.0122 |
| V7-p5-adult-seat3 | V0-p5-adult-seat3 | 0.0000 | -0.0018 | -0.1000 | 0.1237 | -0.0284 |
| V7-p5-mixed-allBuild | V0-p5-mixed-allBuild | 0.0000 | 0.0104 | -0.1276 | -0.0239 | -0.1698 |
| V7-p5-mixed-allSave | V0-p5-mixed-allSave | 0.0000 | 0.0196 | -0.0760 | -0.2212 | -0.3446 |
| V7-p5-mixed-allMixed | V0-p5-mixed-allMixed | 0.0040 | 0.0126 | -0.1061 | 0.0168 | -0.0106 |
| V7-p5-mixed-seat2 | V0-p5-mixed-seat2 | 0.0000 | -0.0018 | -0.1004 | -0.0446 | -0.0444 |
| V7-p5-mixed-seat3 | V0-p5-mixed-seat3 | 0.0000 | -0.0046 | -0.1002 | 0.1777 | -0.0300 |
| V7-p5-kids-allBuild | V0-p5-kids-allBuild | 0.0000 | -0.0020 | -0.1319 | 0.0000 | -0.2434 |
| V7-p5-kids-allSave | V0-p5-kids-allSave | 0.0000 | 0.0178 | -0.0788 | 0.0000 | -0.5794 |
| V7-p5-kids-allMixed | V0-p5-kids-allMixed | 0.0000 | -0.0032 | -0.1227 | 0.1159 | -0.0804 |
| V7-p5-kids-seat2 | V0-p5-kids-seat2 | 0.0000 | 0.0046 | -0.1113 | 0.0000 | -0.0602 |
| V7-p5-kids-seat3 | V0-p5-kids-seat3 | 0.0000 | 0.0016 | -0.1090 | 0.1648 | -0.0492 |
| V7-p6-adult-allBuild | V0-p6-adult-allBuild | 0.0000 | 0.0064 | -0.1537 | -0.0226 | -0.2436 |
| V7-p6-adult-allSave | V0-p6-adult-allSave | 0.0000 | 0.0186 | -0.0976 | -0.2258 | -0.1706 |
| V7-p6-adult-allMixed | V0-p6-adult-allMixed | 0.0054 | 0.0164 | -0.1178 | -0.1298 | 0.0030 |
| V7-p6-adult-seat2 | V0-p6-adult-seat2 | 0.0000 | 0.0086 | -0.1254 | -0.0745 | -0.0082 |
| V7-p6-adult-seat3 | V0-p6-adult-seat3 | 0.0000 | 0.0156 | -0.1227 | 0.0865 | 0.0026 |
| V7-p6-mixed-allBuild | V0-p6-mixed-allBuild | 0.0000 | 0.0090 | -0.1565 | -0.0198 | -0.2608 |
| V7-p6-mixed-allSave | V0-p6-mixed-allSave | 0.0000 | 0.0162 | -0.0946 | -0.2220 | -0.4302 |
| V7-p6-mixed-allMixed | V0-p6-mixed-allMixed | 0.0004 | 0.0044 | -0.1335 | 0.0961 | -0.0116 |
| V7-p6-mixed-seat2 | V0-p6-mixed-seat2 | 0.0000 | 0.0068 | -0.1196 | -0.1154 | -0.0148 |
| V7-p6-mixed-seat3 | V0-p6-mixed-seat3 | 0.0000 | 0.0074 | -0.1280 | 0.2482 | -0.0106 |
| V7-p6-kids-allBuild | V0-p6-kids-allBuild | 0.0000 | 0.0002 | -0.1620 | 0.0000 | -0.3246 |
| V7-p6-kids-allSave | V0-p6-kids-allSave | 0.0000 | 0.0232 | -0.0978 | 0.0000 | -0.6066 |
| V7-p6-kids-allMixed | V0-p6-kids-allMixed | 0.0000 | -0.0068 | -0.1515 | 0.1855 | -0.0878 |
| V7-p6-kids-seat2 | V0-p6-kids-seat2 | 0.0000 | 0.0140 | -0.1299 | 0.0000 | -0.0112 |
| V7-p6-kids-seat3 | V0-p6-kids-seat3 | 0.0000 | 0.0016 | -0.1371 | 0.1586 | -0.0308 |
| V7-p7-adult-allBuild | V0-p7-adult-allBuild | 0.0000 | 0.0200 | -0.1754 | -0.0220 | -0.3090 |
| V7-p7-adult-allSave | V0-p7-adult-allSave | 0.0000 | 0.0176 | -0.1113 | -0.2915 | -0.0694 |
| V7-p7-adult-allMixed | V0-p7-adult-allMixed | 0.0034 | 0.0154 | -0.1352 | -0.1797 | 0.0050 |
| V7-p7-adult-seat2 | V0-p7-adult-seat2 | 0.0000 | 0.0142 | -0.1486 | -0.0774 | -0.0114 |
| V7-p7-adult-seat3 | V0-p7-adult-seat3 | 0.0000 | 0.0106 | -0.1454 | 0.1296 | -0.0370 |
| V7-p7-mixed-allBuild | V0-p7-mixed-allBuild | 0.0000 | 0.0130 | -0.1786 | -0.0176 | -0.2010 |
| V7-p7-mixed-allSave | V0-p7-mixed-allSave | 0.0000 | 0.0238 | -0.1075 | -0.1934 | -0.2280 |
| V7-p7-mixed-allMixed | V0-p7-mixed-allMixed | 0.0014 | 0.0102 | -0.1490 | 0.0035 | -0.0250 |
| V7-p7-mixed-seat2 | V0-p7-mixed-seat2 | 0.0000 | 0.0244 | -0.1435 | -0.0145 | -0.0550 |
| V7-p7-mixed-seat3 | V0-p7-mixed-seat3 | 0.0000 | -0.0036 | -0.1501 | 0.2389 | -0.1006 |
| V7-p7-kids-allBuild | V0-p7-kids-allBuild | 0.0000 | 0.0048 | -0.1840 | 0.0000 | -0.1922 |
| V7-p7-kids-allSave | V0-p7-kids-allSave | 0.0000 | 0.0232 | -0.1114 | 0.0000 | -0.3580 |
| V7-p7-kids-allMixed | V0-p7-kids-allMixed | 0.0000 | -0.0036 | -0.1721 | 0.2035 | -0.0510 |
| V7-p7-kids-seat2 | V0-p7-kids-seat2 | 0.0000 | 0.0146 | -0.1533 | 0.0000 | -0.0942 |
| V7-p7-kids-seat3 | V0-p7-kids-seat3 | 0.0000 | 0.0042 | -0.1603 | 0.1666 | -0.2080 |
| V7-p8-adult-allBuild | V0-p8-adult-allBuild | 0.0000 | 0.0220 | -0.1902 | -0.0203 | -0.3134 |
| V7-p8-adult-allSave | V0-p8-adult-allSave | 0.0000 | 0.0190 | -0.1211 | -0.3333 | -0.0954 |
| V7-p8-adult-allMixed | V0-p8-adult-allMixed | 0.0044 | 0.0102 | -0.1475 | -0.1641 | -0.0080 |
| V7-p8-adult-seat2 | V0-p8-adult-seat2 | 0.0000 | -0.0008 | -0.1555 | -0.0915 | 0.0046 |
| V7-p8-adult-seat3 | V0-p8-adult-seat3 | 0.0000 | 0.0070 | -0.1539 | 0.1807 | -0.0028 |
| V7-p8-mixed-allBuild | V0-p8-mixed-allBuild | 0.0000 | 0.0012 | -0.1941 | -0.0155 | -0.2346 |
| V7-p8-mixed-allSave | V0-p8-mixed-allSave | 0.0000 | 0.0164 | -0.1170 | -0.2344 | -0.2660 |
| V7-p8-mixed-allMixed | V0-p8-mixed-allMixed | 0.0004 | 0.0054 | -0.1651 | 0.0889 | -0.0076 |
| V7-p8-mixed-seat2 | V0-p8-mixed-seat2 | 0.0000 | -0.0036 | -0.1515 | 0.0159 | -0.0020 |
| V7-p8-mixed-seat3 | V0-p8-mixed-seat3 | 0.0000 | -0.0108 | -0.1568 | 0.2553 | -0.0268 |
| V7-p8-kids-allBuild | V0-p8-kids-allBuild | 0.0000 | 0.0096 | -0.1993 | 0.0000 | -0.2184 |
| V7-p8-kids-allSave | V0-p8-kids-allSave | 0.0000 | 0.0310 | -0.1207 | 0.0000 | -0.3740 |
| V7-p8-kids-allMixed | V0-p8-kids-allMixed | 0.0000 | 0.0074 | -0.1869 | 0.2564 | -0.0318 |
| V7-p8-kids-seat2 | V0-p8-kids-seat2 | 0.0000 | 0.0186 | -0.1602 | 0.0000 | -0.0132 |
| V7-p8-kids-seat3 | V0-p8-kids-seat3 | 0.0000 | 0.0050 | -0.1667 | 0.1893 | -0.0520 |
