| job | kind | worker log | total | counted | stop |
|---|---|---|---|---|---|
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t4 | job | the run log | 0 | 0 | 0 |
| t1a | job | the run log | 1 | 0 | 1 |
| wave1 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t0 | job | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t0 | job | the run log | 3 | 0 | 3 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t0b | job | the run log | 0 | 0 | 0 |
| t0 | job | the run log | 0 | 0 | 0 |
| wave1-t0b | review | the run log | 1 | 0 | 1 || t1a | job | the run log | 0 | 0 | 0 |
| wave2 | review | the run log | 0 | 0 | 0 |
| t1b | job | the run log | 0 | 0 | 0 |
| wave3 | review | the run log | 0 | 0 | 0 |
| t2a | job | the run log | 0 | 0 | 0 |
| wave4 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t2b | job | the run log | 0 | 0 | 0 |
| wave5 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t2c | job | the run log | 1 | 0 | 1 |
| wave6 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t2c | job | the run log | 0 | 0 | 0 |
| t3a | job | the run log | 0 | 0 | 0 |
| wave7 | review | the run log | 0 | 0 | 0 |
| t3b | job | the run log | 1 | 1 | 0 |
| wave8 | review | the run log | 0 | 0 | 0 |
| wave9 | review | the run log | 0 | 0 | 0 |
| run-review | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| f1 | job | the run log | 1 | 1 | 0 |
| f2 | job | the run log | 0 | 0 | 0 |
| f3 | job | the run log | 0 | 0 | 0 |
| wave10 | review | the run log | 0 | 0 | 0 |
| wave11 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| r1 | job | the run log | 0 | 0 | 0 |
| wave12 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| r2 | job | the run log | 0 | 0 | 0 |
| r3 | job | the run log | 0 | 0 | 0 |
| wave13 | review | the run log | 0 | 0 | 0 |
| wave14 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| r4 | job | the run log | 0 | 0 | 0 |
| wave15 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| r5 | job | the run log | 0 | 0 | 0 |
| wave16 | review | the run log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| f4 | job | the run log | 0 | 0 | 0 |
| r6 | job | the run log | 0 | 0 | 0 |
| wave17 | review | the run log | 0 | 0 | 0 |
| wave18 | review | the run log | 0 | 0 | 0 |

owner: wave1-t0b STOP row (a review worker ran a command with a `SELFTEST_ONLY=x-test.sh` prefix). Cause: the t0b brief, step 2 (commit f959cb2d, line 9 of t0b.md), said "first run `SELFTEST_ONLY=x-test.sh bash tools/tests/check-scope-test.sh` on the old file (the case must FAIL) ... then run it again the same way". Brief fixed in f40f9969 (no env prefix). Standing owner rule Dec 2: "For issues caused by an incorrect driver brief, you may correct and continue without my intervention. Only stop and ask if you cannot come to an agreement with fable or if you both deem the risk to be high", applied by main + Fable, owner told after.
