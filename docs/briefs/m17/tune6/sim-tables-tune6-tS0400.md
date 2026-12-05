# Tune6 study: night simulator tables

Seed 17, 5000 nights per cell, team chance 0.4.
Metrics: cpr = champion reaches the Plaza, scr = shared crowns, brk = broke rate (stops where a player could not afford a tile), bhd = bottom-half end distance (mean road tiles left to the Plaza for the bottom half at the end), cbk = comeback rate (nights where a bottom-half player after game 2 ends in the top half).
A range lo[X]-hi[Y] is the lowest and the highest value over the five seat mixes; the code says which mix gave it (Bu allBuild, Sa allSave, Mx allMixed, s2 seat2, s3 seat3). Shares are between 0 and 1.

## Ranges over the mixes

- V0 adult p5: cpr 0.9830[Mx]-1.0000[Bu]; scr 0.0792[Mx]-0.1440[Bu]; brk 0.1067[Sa]-0.1693[Bu]; bhd 1.0806[Bu]-2.6699[Mx]; cbk 0.5404[Bu]-0.8528[s2]
- V0 mixed p5: cpr 0.9938[Mx]-1.0000[Bu]; scr 0.0928[Mx]-0.1426[s2]; brk 0.1034[Sa]-0.1718[Bu]; bhd 1.0733[Bu]-2.3066[Mx]; cbk 0.4644[Bu]-0.8878[Sa]
- V0 kids p5: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1194[s3]-0.1448[Bu]; brk 0.1162[Sa]-0.1876[Bu]; bhd 0.0000[Sa]-1.3276[Mx]; cbk 0.4246[Bu]-0.9044[s3]
- V0 adult p6: cpr 0.9896[Mx]-1.0000[Bu]; scr 0.0914[Mx]-0.1418[s2]; brk 0.1258[Sa]-0.1948[Bu]; bhd 1.0719[Bu]-2.5164[Mx]; cbk 0.6726[Bu]-0.9544[s2]
- V0 mixed p6: cpr 0.9986[Mx]-1.0000[Bu]; scr 0.1056[Mx]-0.1466[Bu]; brk 0.1253[Sa]-0.2026[Bu]; bhd 1.0732[Bu]-2.0467[Mx]; cbk 0.5802[Bu]-0.9620[Sa]
- V0 kids p6: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1330[s3]-0.1540[Bu]; brk 0.1322[Sa]-0.2101[Bu]; bhd 0.0000[Sa]-1.2722[Mx]; cbk 0.5816[Bu]-0.9546[s3]
- V0 adult p7: cpr 0.9944[Mx]-1.0000[Bu]; scr 0.1232[Mx]-0.1600[s2]; brk 0.1361[Sa]-0.2090[Bu]; bhd 1.0650[Bu]-2.6274[Mx]; cbk 0.5200[Bu]-0.8966[s2]
- V0 mixed p7: cpr 0.9982[Mx]-1.0000[Bu]; scr 0.1328[Mx]-0.1702[Bu]; brk 0.1309[Sa]-0.2121[Bu]; bhd 1.0583[Bu]-2.2257[Mx]; cbk 0.4260[Bu]-0.9282[s2]
- V0 kids p7: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1488[s3]-0.1652[Bu]; brk 0.1444[Sa]-0.2270[Bu]; bhd 0.0000[Sa]-1.2700[Mx]; cbk 0.3532[Bu]-0.8922[s3]
- V0 adult p8: cpr 0.9964[Mx]-1.0000[Bu]; scr 0.1372[Mx]-0.1738[Bu]; brk 0.1465[Sa]-0.2234[Bu]; bhd 1.0524[Bu]-2.5020[Mx]; cbk 0.5970[Bu]-0.9648[s2]
- V0 mixed p8: cpr 0.9992[Mx]-1.0000[Bu]; scr 0.1508[Mx]-0.1868[Bu]; brk 0.1441[Sa]-0.2317[Bu]; bhd 1.0633[Bu]-2.0437[Mx]; cbk 0.5022[Bu]-0.9716[s2]
- V0 kids p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1650[Mx]-0.1738[Sa]; brk 0.1522[Sa]-0.2394[Bu]; bhd 0.0000[Sa]-1.2444[Mx]; cbk 0.4798[Bu]-0.9698[s3]
- V6 adult p5: cpr 0.9818[Mx]-1.0000[Bu]; scr 0.0800[Mx]-0.1320[Bu]; brk 0.0766[Sa]-0.1259[Bu]; bhd 1.0800[Bu]-2.6311[Mx]; cbk 0.5254[Bu]-0.8676[s2]
- V6 mixed p5: cpr 0.9974[Mx]-1.0000[Bu]; scr 0.0890[Mx]-0.1388[Bu]; brk 0.0741[Sa]-0.1289[Bu]; bhd 1.0790[Bu]-2.3115[Mx]; cbk 0.4912[Bu]-0.8948[s3]
- V6 kids p5: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1090[s3]-0.1458[Bu]; brk 0.0844[Sa]-0.1444[Bu]; bhd 0.0000[Sa]-1.3605[Mx]; cbk 0.4398[Bu]-0.9040[s3]
- V6 adult p6: cpr 0.9920[Mx]-1.0000[Bu]; scr 0.0988[Mx]-0.1510[Bu]; brk 0.0750[Sa]-0.1260[Bu]; bhd 1.0616[Bu]-2.4425[Mx]; cbk 0.6080[Bu]-0.9666[s2]
- V6 mixed p6: cpr 0.9982[Mx]-1.0000[Bu]; scr 0.1068[Mx]-0.1512[Bu]; brk 0.0769[Sa]-0.1333[Bu]; bhd 1.0734[Bu]-2.1080[Mx]; cbk 0.5644[Bu]-0.9570[s2]
- V6 kids p6: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1256[s3]-0.1608[Bu]; brk 0.0801[Sa]-0.1390[Bu]; bhd 0.0000[Sa]-1.3495[Mx]; cbk 0.5724[Bu]-0.9576[s3]
- V6 adult p7: cpr 0.9964[Mx]-1.0000[Bu]; scr 0.1188[Mx]-0.1622[Bu]; brk 0.0703[Sa]-0.1195[Bu]; bhd 1.0541[Bu]-2.5163[Mx]; cbk 0.4868[Bu]-0.9168[s2]
- V6 mixed p7: cpr 0.9992[Mx]-1.0000[Bu]; scr 0.1202[Mx]-0.1534[Bu]; brk 0.0691[Sa]-0.1216[Bu]; bhd 1.0623[Bu]-2.2283[Mx]; cbk 0.4880[Bu]-0.9418[Sa]
- V6 kids p7: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1444[s3]-0.1694[Bu]; brk 0.0766[Sa]-0.1332[Bu]; bhd 0.0000[Sa]-1.3672[Mx]; cbk 0.4678[Bu]-0.8762[s3]
- V6 adult p8: cpr 0.9978[Mx]-1.0000[Bu]; scr 0.1280[Mx]-0.1786[Bu]; brk 0.0703[Sa]-0.1196[Bu]; bhd 1.0452[Bu]-2.3777[Mx]; cbk 0.5670[Bu]-0.9804[s2]
- V6 mixed p8: cpr 0.9996[Mx]-1.0000[Bu]; scr 0.1270[Mx]-0.1704[Bu]; brk 0.0718[Sa]-0.1260[Bu]; bhd 1.0634[Bu]-2.0802[Mx]; cbk 0.5542[Bu]-0.9740[s2]
- V6 kids p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1534[s2]-0.1830[Bu]; brk 0.0741[Sa]-0.1301[Bu]; bhd 0.0000[Sa]-1.3711[Mx]; cbk 0.5620[Bu]-0.9670[s3]
- V7 adult p5: cpr 0.9854[Mx]-1.0000[Bu]; scr 0.0898[Mx]-0.1468[Sa]; brk 0.0465[Sa]-0.0804[Bu]; bhd 1.0600[Bu]-2.5545[Mx]; cbk 0.3974[Bu]-0.8564[s2]
- V7 mixed p5: cpr 0.9978[Mx]-1.0000[Bu]; scr 0.0910[Mx]-0.1492[Sa]; brk 0.0456[Sa]-0.0806[Bu]; bhd 1.0683[Bu]-2.3175[Mx]; cbk 0.3800[Bu]-0.8754[s3]
- V7 kids p5: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.0998[s3]-0.1542[Sa]; brk 0.0541[Sa]-0.0941[Bu]; bhd 0.0000[Sa]-1.4141[Mx]; cbk 0.3216[Bu]-0.8842[s3]
- V7 adult p6: cpr 0.9934[Mx]-1.0000[Bu]; scr 0.1026[Mx]-0.1552[s2]; brk 0.0505[Sa]-0.0874[Bu]; bhd 1.0670[Bu]-2.4087[Mx]; cbk 0.4964[Bu]-0.9592[s2]
- V7 mixed p6: cpr 0.9986[Mx]-1.0000[Bu]; scr 0.1134[Mx]-0.1574[Bu]; brk 0.0529[Sa]-0.0923[Bu]; bhd 1.0732[Bu]-2.0994[Mx]; cbk 0.4382[Bu]-0.9516[s2]
- V7 kids p6: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1142[s3]-0.1616[Bu]; brk 0.0551[Sa]-0.0958[Bu]; bhd 0.0000[Sa]-1.3932[Mx]; cbk 0.4222[Bu]-0.9422[s3]
- V7 adult p7: cpr 0.9978[Mx]-1.0000[Bu]; scr 0.1218[Mx]-0.1724[Sa]; brk 0.0494[Sa]-0.0851[Bu]; bhd 1.0483[Bu]-2.4855[Mx]; cbk 0.3132[Bu]-0.9018[s2]
- V7 mixed p7: cpr 0.9988[Mx]-1.0000[Bu]; scr 0.1258[Mx]-0.1646[Bu]; brk 0.0485[Sa]-0.0848[Bu]; bhd 1.0564[Bu]-2.2211[Mx]; cbk 0.3286[Bu]-0.9014[s2]
- V7 kids p7: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1364[s3]-0.1818[Sa]; brk 0.0552[Sa]-0.0955[Bu]; bhd 0.0000[Sa]-1.4190[Mx]; cbk 0.2742[Bu]-0.7802[s3]
- V7 adult p8: cpr 0.9978[Mx]-1.0000[Bu]; scr 0.1320[Mx]-0.1848[Sa]; brk 0.0520[Sa]-0.0896[Bu]; bhd 1.0378[Bu]-2.3689[Mx]; cbk 0.3874[Bu]-0.9778[s2]
- V7 mixed p8: cpr 0.9998[Mx]-1.0000[Bu]; scr 0.1392[Mx]-0.1786[s2]; brk 0.0537[Sa]-0.0943[Bu]; bhd 1.0631[Bu]-2.1005[Mx]; cbk 0.3728[Bu]-0.9720[s2]
- V7 kids p8: cpr 1.0000[Bu]-1.0000[Bu]; scr 0.1604[Mx]-0.2028[Sa]; brk 0.0556[Sa]-0.0971[Bu]; bhd 0.0000[Sa]-1.4107[Mx]; cbk 0.3690[Bu]-0.9454[s3]


## Paired differences V6 - V0

| row_id | row_id_v0 | d_cpr | d_scr | d_brk | d_bhd | d_cbk |
| --- | --- | --- | --- | --- | --- | --- |
| V6-p5-adult-allBuild | V0-p5-adult-allBuild | 0.0000 | -0.0120 | -0.0435 | -0.0006 | -0.0150 |
| V6-p5-adult-allSave | V0-p5-adult-allSave | 0.0000 | 0.0020 | -0.0302 | -0.0274 | 0.0030 |
| V6-p5-adult-allMixed | V0-p5-adult-allMixed | -0.0012 | 0.0008 | -0.0350 | -0.0388 | -0.0088 |
| V6-p5-adult-seat2 | V0-p5-adult-seat2 | 0.0000 | -0.0174 | -0.0383 | -0.0086 | 0.0148 |
| V6-p5-adult-seat3 | V0-p5-adult-seat3 | 0.0000 | -0.0104 | -0.0366 | 0.0374 | 0.0126 |
| V6-p5-mixed-allBuild | V0-p5-mixed-allBuild | 0.0000 | 0.0008 | -0.0429 | 0.0057 | 0.0268 |
| V6-p5-mixed-allSave | V0-p5-mixed-allSave | 0.0000 | 0.0078 | -0.0293 | -0.0404 | -0.0038 |
| V6-p5-mixed-allMixed | V0-p5-mixed-allMixed | 0.0036 | -0.0038 | -0.0375 | 0.0049 | 0.0156 |
| V6-p5-mixed-seat2 | V0-p5-mixed-seat2 | 0.0000 | -0.0080 | -0.0346 | -0.0568 | 0.0066 |
| V6-p5-mixed-seat3 | V0-p5-mixed-seat3 | 0.0000 | -0.0056 | -0.0356 | 0.0625 | 0.0110 |
| V6-p5-kids-allBuild | V0-p5-kids-allBuild | 0.0000 | 0.0010 | -0.0432 | 0.0000 | 0.0152 |
| V6-p5-kids-allSave | V0-p5-kids-allSave | 0.0000 | 0.0036 | -0.0317 | 0.0000 | -0.0328 |
| V6-p5-kids-allMixed | V0-p5-kids-allMixed | 0.0000 | -0.0088 | -0.0409 | 0.0329 | 0.0154 |
| V6-p5-kids-seat2 | V0-p5-kids-seat2 | 0.0000 | -0.0046 | -0.0387 | 0.0000 | 0.0146 |
| V6-p5-kids-seat3 | V0-p5-kids-seat3 | 0.0000 | -0.0104 | -0.0386 | 0.0390 | -0.0004 |
| V6-p6-adult-allBuild | V0-p6-adult-allBuild | 0.0000 | 0.0102 | -0.0687 | -0.0103 | -0.0646 |
| V6-p6-adult-allSave | V0-p6-adult-allSave | 0.0000 | -0.0040 | -0.0508 | -0.0897 | -0.0024 |
| V6-p6-adult-allMixed | V0-p6-adult-allMixed | 0.0024 | 0.0074 | -0.0562 | -0.0740 | -0.0078 |
| V6-p6-adult-seat2 | V0-p6-adult-seat2 | 0.0000 | 0.0010 | -0.0595 | -0.0313 | 0.0122 |
| V6-p6-adult-seat3 | V0-p6-adult-seat3 | 0.0000 | -0.0048 | -0.0581 | 0.0229 | 0.0084 |
| V6-p6-mixed-allBuild | V0-p6-mixed-allBuild | 0.0000 | 0.0046 | -0.0693 | 0.0003 | -0.0158 |
| V6-p6-mixed-allSave | V0-p6-mixed-allSave | 0.0000 | 0.0012 | -0.0485 | -0.0748 | -0.0278 |
| V6-p6-mixed-allMixed | V0-p6-mixed-allMixed | -0.0004 | 0.0012 | -0.0617 | 0.0612 | 0.0034 |
| V6-p6-mixed-seat2 | V0-p6-mixed-seat2 | 0.0000 | -0.0052 | -0.0546 | -0.0727 | -0.0010 |
| V6-p6-mixed-seat3 | V0-p6-mixed-seat3 | 0.0000 | -0.0044 | -0.0597 | 0.1058 | 0.0096 |
| V6-p6-kids-allBuild | V0-p6-kids-allBuild | 0.0000 | 0.0068 | -0.0712 | 0.0000 | -0.0092 |
| V6-p6-kids-allSave | V0-p6-kids-allSave | 0.0000 | -0.0010 | -0.0521 | 0.0000 | -0.0264 |
| V6-p6-kids-allMixed | V0-p6-kids-allMixed | 0.0000 | -0.0042 | -0.0679 | 0.0772 | 0.0134 |
| V6-p6-kids-seat2 | V0-p6-kids-seat2 | 0.0000 | -0.0006 | -0.0616 | 0.0000 | 0.0050 |
| V6-p6-kids-seat3 | V0-p6-kids-seat3 | 0.0000 | -0.0074 | -0.0640 | 0.0599 | 0.0030 |
| V6-p7-adult-allBuild | V0-p7-adult-allBuild | 0.0000 | 0.0028 | -0.0895 | -0.0109 | -0.0332 |
| V6-p7-adult-allSave | V0-p7-adult-allSave | 0.0000 | 0.0010 | -0.0658 | -0.1250 | 0.0630 |
| V6-p7-adult-allMixed | V0-p7-adult-allMixed | 0.0020 | -0.0044 | -0.0727 | -0.1111 | -0.0002 |
| V6-p7-adult-seat2 | V0-p7-adult-seat2 | 0.0000 | -0.0106 | -0.0802 | -0.0519 | 0.0202 |
| V6-p7-adult-seat3 | V0-p7-adult-seat3 | 0.0000 | -0.0090 | -0.0783 | 0.0203 | 0.0148 |
| V6-p7-mixed-allBuild | V0-p7-mixed-allBuild | 0.0000 | -0.0168 | -0.0905 | 0.0040 | 0.0620 |
| V6-p7-mixed-allSave | V0-p7-mixed-allSave | 0.0000 | -0.0024 | -0.0618 | -0.1230 | 0.0974 |
| V6-p7-mixed-allMixed | V0-p7-mixed-allMixed | 0.0010 | -0.0126 | -0.0785 | 0.0026 | -0.0064 |
| V6-p7-mixed-seat2 | V0-p7-mixed-seat2 | 0.0000 | -0.0122 | -0.0736 | -0.0664 | -0.0012 |
| V6-p7-mixed-seat3 | V0-p7-mixed-seat3 | 0.0000 | -0.0152 | -0.0783 | 0.1156 | 0.0060 |
| V6-p7-kids-allBuild | V0-p7-kids-allBuild | 0.0000 | 0.0042 | -0.0938 | 0.0000 | 0.1146 |
| V6-p7-kids-allSave | V0-p7-kids-allSave | 0.0000 | 0.0022 | -0.0679 | 0.0000 | 0.1270 |
| V6-p7-kids-allMixed | V0-p7-kids-allMixed | 0.0000 | -0.0064 | -0.0887 | 0.0972 | 0.0650 |
| V6-p7-kids-seat2 | V0-p7-kids-seat2 | 0.0000 | 0.0014 | -0.0830 | 0.0000 | 0.0064 |
| V6-p7-kids-seat3 | V0-p7-kids-seat3 | 0.0000 | -0.0044 | -0.0854 | 0.0463 | -0.0160 |
| V6-p8-adult-allBuild | V0-p8-adult-allBuild | 0.0000 | 0.0048 | -0.1037 | -0.0072 | -0.0300 |
| V6-p8-adult-allSave | V0-p8-adult-allSave | 0.0000 | 0.0062 | -0.0762 | -0.1691 | 0.0422 |
| V6-p8-adult-allMixed | V0-p8-adult-allMixed | 0.0014 | -0.0092 | -0.0841 | -0.1243 | -0.0032 |
| V6-p8-adult-seat2 | V0-p8-adult-seat2 | 0.0000 | -0.0056 | -0.0904 | -0.0504 | 0.0156 |
| V6-p8-adult-seat3 | V0-p8-adult-seat3 | 0.0000 | -0.0070 | -0.0889 | 0.0680 | 0.0098 |
| V6-p8-mixed-allBuild | V0-p8-mixed-allBuild | 0.0000 | -0.0164 | -0.1057 | 0.0001 | 0.0520 |
| V6-p8-mixed-allSave | V0-p8-mixed-allSave | 0.0000 | 0.0044 | -0.0723 | -0.1108 | 0.0826 |
| V6-p8-mixed-allMixed | V0-p8-mixed-allMixed | 0.0004 | -0.0238 | -0.0925 | 0.0366 | 0.0134 |
| V6-p8-mixed-seat2 | V0-p8-mixed-seat2 | 0.0000 | -0.0130 | -0.0856 | -0.0547 | 0.0024 |
| V6-p8-mixed-seat3 | V0-p8-mixed-seat3 | 0.0000 | -0.0156 | -0.0887 | 0.0976 | 0.0120 |
| V6-p8-kids-allBuild | V0-p8-kids-allBuild | 0.0000 | 0.0132 | -0.1092 | 0.0000 | 0.0822 |
| V6-p8-kids-allSave | V0-p8-kids-allSave | 0.0000 | -0.0060 | -0.0781 | 0.0000 | 0.1210 |
| V6-p8-kids-allMixed | V0-p8-kids-allMixed | 0.0000 | -0.0036 | -0.1036 | 0.1267 | 0.0608 |
| V6-p8-kids-seat2 | V0-p8-kids-seat2 | 0.0000 | -0.0150 | -0.0944 | 0.0000 | 0.0022 |
| V6-p8-kids-seat3 | V0-p8-kids-seat3 | 0.0000 | -0.0136 | -0.0965 | 0.0667 | -0.0028 |


## Paired differences V7 - V0

| row_id | row_id_v0 | d_cpr | d_scr | d_brk | d_bhd | d_cbk |
| --- | --- | --- | --- | --- | --- | --- |
| V7-p5-adult-allBuild | V0-p5-adult-allBuild | 0.0000 | 0.0022 | -0.0889 | -0.0206 | -0.1430 |
| V7-p5-adult-allSave | V0-p5-adult-allSave | 0.0000 | 0.0226 | -0.0602 | -0.1086 | -0.0674 |
| V7-p5-adult-allMixed | V0-p5-adult-allMixed | 0.0024 | 0.0106 | -0.0699 | -0.1154 | -0.0104 |
| V7-p5-adult-seat2 | V0-p5-adult-seat2 | 0.0000 | -0.0060 | -0.0784 | -0.0144 | 0.0036 |
| V7-p5-adult-seat3 | V0-p5-adult-seat3 | 0.0000 | -0.0044 | -0.0729 | 0.0406 | -0.0004 |
| V7-p5-mixed-allBuild | V0-p5-mixed-allBuild | 0.0000 | 0.0032 | -0.0912 | -0.0050 | -0.0844 |
| V7-p5-mixed-allSave | V0-p5-mixed-allSave | 0.0000 | 0.0284 | -0.0578 | -0.1311 | -0.1822 |
| V7-p5-mixed-allMixed | V0-p5-mixed-allMixed | 0.0040 | -0.0018 | -0.0762 | 0.0109 | -0.0120 |
| V7-p5-mixed-seat2 | V0-p5-mixed-seat2 | 0.0000 | -0.0046 | -0.0745 | 0.0114 | -0.0170 |
| V7-p5-mixed-seat3 | V0-p5-mixed-seat3 | 0.0000 | -0.0096 | -0.0730 | 0.0985 | -0.0084 |
| V7-p5-kids-allBuild | V0-p5-kids-allBuild | 0.0000 | 0.0052 | -0.0936 | 0.0000 | -0.1030 |
| V7-p5-kids-allSave | V0-p5-kids-allSave | 0.0000 | 0.0154 | -0.0621 | 0.0000 | -0.3302 |
| V7-p5-kids-allMixed | V0-p5-kids-allMixed | 0.0000 | -0.0008 | -0.0878 | 0.0865 | -0.0332 |
| V7-p5-kids-seat2 | V0-p5-kids-seat2 | 0.0000 | 0.0114 | -0.0816 | 0.0000 | -0.0402 |
| V7-p5-kids-seat3 | V0-p5-kids-seat3 | 0.0000 | -0.0196 | -0.0798 | 0.0936 | -0.0202 |
| V7-p6-adult-allBuild | V0-p6-adult-allBuild | 0.0000 | 0.0134 | -0.1074 | -0.0049 | -0.1762 |
| V7-p6-adult-allSave | V0-p6-adult-allSave | 0.0000 | 0.0160 | -0.0753 | -0.1483 | -0.0868 |
| V7-p6-adult-allMixed | V0-p6-adult-allMixed | 0.0038 | 0.0112 | -0.0851 | -0.1077 | -0.0122 |
| V7-p6-adult-seat2 | V0-p6-adult-seat2 | 0.0000 | 0.0134 | -0.0909 | -0.0431 | 0.0048 |
| V7-p6-adult-seat3 | V0-p6-adult-seat3 | 0.0000 | 0.0048 | -0.0888 | 0.0413 | 0.0018 |
| V7-p6-mixed-allBuild | V0-p6-mixed-allBuild | 0.0000 | 0.0108 | -0.1103 | 0.0001 | -0.1420 |
| V7-p6-mixed-allSave | V0-p6-mixed-allSave | 0.0000 | 0.0192 | -0.0724 | -0.1431 | -0.2438 |
| V7-p6-mixed-allMixed | V0-p6-mixed-allMixed | 0.0000 | 0.0078 | -0.0952 | 0.0527 | -0.0156 |
| V7-p6-mixed-seat2 | V0-p6-mixed-seat2 | 0.0000 | 0.0106 | -0.0880 | -0.0395 | -0.0064 |
| V7-p6-mixed-seat3 | V0-p6-mixed-seat3 | 0.0000 | 0.0000 | -0.0927 | 0.1423 | -0.0052 |
| V7-p6-kids-allBuild | V0-p6-kids-allBuild | 0.0000 | 0.0076 | -0.1143 | 0.0000 | -0.1594 |
| V7-p6-kids-allSave | V0-p6-kids-allSave | 0.0000 | 0.0164 | -0.0771 | 0.0000 | -0.3438 |
| V7-p6-kids-allMixed | V0-p6-kids-allMixed | 0.0000 | -0.0156 | -0.1076 | 0.1210 | -0.0422 |
| V7-p6-kids-seat2 | V0-p6-kids-seat2 | 0.0000 | 0.0130 | -0.0957 | 0.0000 | -0.0052 |
| V7-p6-kids-seat3 | V0-p6-kids-seat3 | 0.0000 | -0.0188 | -0.1000 | 0.0959 | -0.0124 |
| V7-p7-adult-allBuild | V0-p7-adult-allBuild | 0.0000 | 0.0026 | -0.1239 | -0.0166 | -0.2068 |
| V7-p7-adult-allSave | V0-p7-adult-allSave | 0.0000 | 0.0152 | -0.0867 | -0.1798 | -0.0304 |
| V7-p7-adult-allMixed | V0-p7-adult-allMixed | 0.0034 | -0.0014 | -0.0982 | -0.1418 | -0.0036 |
| V7-p7-adult-seat2 | V0-p7-adult-seat2 | 0.0000 | 0.0000 | -0.1091 | -0.0617 | 0.0052 |
| V7-p7-adult-seat3 | V0-p7-adult-seat3 | 0.0000 | -0.0042 | -0.1065 | 0.0457 | -0.0136 |
| V7-p7-mixed-allBuild | V0-p7-mixed-allBuild | 0.0000 | -0.0056 | -0.1273 | -0.0019 | -0.0974 |
| V7-p7-mixed-allSave | V0-p7-mixed-allSave | 0.0000 | 0.0094 | -0.0824 | -0.1684 | -0.1236 |
| V7-p7-mixed-allMixed | V0-p7-mixed-allMixed | 0.0006 | -0.0070 | -0.1069 | -0.0045 | -0.0198 |
| V7-p7-mixed-seat2 | V0-p7-mixed-seat2 | 0.0000 | 0.0012 | -0.1056 | 0.0275 | -0.0268 |
| V7-p7-mixed-seat3 | V0-p7-mixed-seat3 | 0.0000 | -0.0128 | -0.1089 | 0.1586 | -0.0350 |
| V7-p7-kids-allBuild | V0-p7-kids-allBuild | 0.0000 | 0.0118 | -0.1315 | 0.0000 | -0.0790 |
| V7-p7-kids-allSave | V0-p7-kids-allSave | 0.0000 | 0.0212 | -0.0893 | 0.0000 | -0.2034 |
| V7-p7-kids-allMixed | V0-p7-kids-allMixed | 0.0000 | -0.0084 | -0.1239 | 0.1490 | -0.0146 |
| V7-p7-kids-seat2 | V0-p7-kids-seat2 | 0.0000 | 0.0118 | -0.1137 | 0.0000 | -0.0604 |
| V7-p7-kids-seat3 | V0-p7-kids-seat3 | 0.0000 | -0.0124 | -0.1176 | 0.0822 | -0.1120 |
| V7-p8-adult-allBuild | V0-p8-adult-allBuild | 0.0000 | 0.0070 | -0.1338 | -0.0146 | -0.2096 |
| V7-p8-adult-allSave | V0-p8-adult-allSave | 0.0000 | 0.0238 | -0.0945 | -0.2222 | -0.0536 |
| V7-p8-adult-allMixed | V0-p8-adult-allMixed | 0.0014 | -0.0052 | -0.1062 | -0.1331 | -0.0086 |
| V7-p8-adult-seat2 | V0-p8-adult-seat2 | 0.0000 | 0.0032 | -0.1145 | -0.0683 | 0.0130 |
| V7-p8-adult-seat3 | V0-p8-adult-seat3 | 0.0000 | 0.0018 | -0.1126 | 0.0846 | 0.0022 |
| V7-p8-mixed-allBuild | V0-p8-mixed-allBuild | 0.0000 | -0.0120 | -0.1374 | -0.0002 | -0.1294 |
| V7-p8-mixed-allSave | V0-p8-mixed-allSave | 0.0000 | 0.0162 | -0.0904 | -0.1610 | -0.1534 |
| V7-p8-mixed-allMixed | V0-p8-mixed-allMixed | 0.0006 | -0.0116 | -0.1175 | 0.0569 | -0.0084 |
| V7-p8-mixed-seat2 | V0-p8-mixed-seat2 | 0.0000 | -0.0034 | -0.1125 | 0.0320 | 0.0004 |
| V7-p8-mixed-seat3 | V0-p8-mixed-seat3 | 0.0000 | -0.0204 | -0.1144 | 0.1401 | -0.0046 |
| V7-p8-kids-allBuild | V0-p8-kids-allBuild | 0.0000 | 0.0282 | -0.1423 | 0.0000 | -0.1108 |
| V7-p8-kids-allSave | V0-p8-kids-allSave | 0.0000 | 0.0290 | -0.0965 | 0.0000 | -0.2158 |
| V7-p8-kids-allMixed | V0-p8-kids-allMixed | 0.0000 | -0.0046 | -0.1342 | 0.1663 | -0.0060 |
| V7-p8-kids-seat2 | V0-p8-kids-seat2 | 0.0000 | 0.0136 | -0.1200 | 0.0000 | -0.0132 |
| V7-p8-kids-seat3 | V0-p8-kids-seat3 | 0.0000 | -0.0064 | -0.1233 | 0.0979 | -0.0244 |
